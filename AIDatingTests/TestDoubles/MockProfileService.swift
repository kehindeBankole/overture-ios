import Foundation
@testable import AIDating

// MOCK: in-memory profile service that mirrors the backend rules for previews, tests
// and running without the server. Not for production.
actor MockProfileService: ProfileService {
    private var profile: Profile
    private let now: @Sendable () -> Date
    private(set) var receivedPatches: [ProfilePatch] = []

    init(profile: Profile = .empty, now: @escaping @Sendable () -> Date = { .now }) {
        self.profile = profile
        self.now = now
    }

    func fetchMyProfile() async throws -> Profile { profile }

    func updateMyProfile(_ patch: ProfilePatch) async throws -> MeResponse {
        receivedPatches.append(patch)
        guard !patch.isEmpty else {
            throw APIError(statusCode: 400, code: .badRequest, message: "Request body must not be empty")
        }
        if let name = patch.displayName {
            let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
            guard (1...50).contains(trimmed.count) else {
                throw APIError(statusCode: 400, code: .validationFailed, message: "Validation failed", fields: [APIFieldError(path: "displayName", message: "Keep your name under 50 characters.")])
            }
            profile.displayName = trimmed
        }
        if let dob = patch.dateOfBirth {
            if profile.status == .complete, dob != profile.dateOfBirth {
                throw APIError(statusCode: 409, code: .dateOfBirthLocked, message: "Date of birth cannot be changed after onboarding")
            }
            guard let date = BirthDate.date(from: dob) else {
                throw APIError(statusCode: 400, code: .validationFailed, message: "Validation failed", fields: [APIFieldError(path: "dateOfBirth", message: "Enter a valid date of birth.")])
            }
            if BirthDate.age(of: date, on: now()) < BirthDate.minimumAge {
                throw APIError(statusCode: 403, code: .underAge, message: "You must be at least 18")
            }
            profile.dateOfBirth = dob
        }
        if let country = patch.country { profile.country = country.uppercased() }
        if let gender = patch.gender { profile.gender = gender }
        if let show = patch.showGenderOnProfile { profile.showGenderOnProfile = show }
        if let interestedIn = patch.interestedIn {
            guard (1...3).contains(interestedIn.count), Set(interestedIn).count == interestedIn.count else {
                throw APIError(statusCode: 400, code: .validationFailed, message: "Validation failed", fields: [APIFieldError(path: "interestedIn", message: "Choose up to three options.")])
            }
            profile.interestedIn = interestedIn
        }
        if let bio = patch.bio { profile.bio = bio }

        let complete = profile.displayName != nil && profile.dateOfBirth != nil
            && profile.gender != nil && !profile.interestedIn.isEmpty
        profile.status = complete ? .complete : .draft
        profile.dateOfBirthLocked = complete
        // MOCK: dating settings live in another mock, so the step is derived as if mode is unset.
        return MeResponse(
            user: .init(id: "mock-user", email: "mock@example.com"),
            profile: profile,
            datingSettings: .empty,
            onboardingStep: .derive(profile: profile, settings: .empty)
        )
    }

    private(set) var receivedDetails: [DetailPatch] = []
    private var detailError: (any Error)?

    func failNextDetail(with error: any Error) {
        detailError = error
    }

    func updateDetail(_ patch: DetailPatch) async throws -> MeResponse {
        if let detailError {
            self.detailError = nil
            throw detailError
        }
        receivedDetails.append(patch)
        switch patch {
        case .relationshipGoal(let v): profile.details.relationshipGoal = v
        case .heightCm(let v): profile.details.heightCm = v
        case .jobTitle(let v): profile.details.jobTitle = v
        case .education(let v): profile.details.education = v
        case .hometown(let v): profile.details.hometown = v
        case .area(let v): profile.details.area = v
        case .languages(let v): profile.details.languages = v
        case .religion(let v): profile.details.religion = v
        case .drinking(let v): profile.details.drinking = v
        case .smoking(let v): profile.details.smoking = v
        case .hasChildren(let v): profile.details.hasChildren = v
        case .familyPlans(let v): profile.details.familyPlans = v
        case .interests(let v): profile.details.interests = v
        case .prompts(let v): profile.details.prompts = v
        }
        return MeResponse(user: .init(id: "mock-user", email: "mock@example.com"), profile: profile,
                          datingSettings: .empty, onboardingStep: .derive(profile: profile, settings: .empty))
    }
}
