/// Machine-readable error `code`. Branch on this, never on `message`.
/// Unrecognised codes decode to `.unknown` and are shown as a generic error.
nonisolated enum APIErrorCode: String, Decodable, Sendable {
    case validationFailed = "VALIDATION_FAILED"
    case underAge = "UNDER_18"
    case dateOfBirthLocked = "DOB_LOCKED"
    case emailTaken = "EMAIL_TAKEN"
    case weakPassword = "WEAK_PASSWORD"
    case agentConsentRequired = "AGENT_CONSENT_REQUIRED"
    /// Wrong, expired, used or unknown reset code (also after 5 wrong tries).
    case invalidResetCode = "INVALID_RESET_CODE"
    /// The reset token expired (10 min) or was already used. Restart the reset from the email step.
    case invalidResetToken = "INVALID_RESET_TOKEN"
    /// The file isn't a JPEG, PNG, WebP or HEIC photo.
    case unsupportedPhoto = "UNSUPPORTED_PHOTO"
    /// Over 15 MB (413).
    case fileTooLarge = "FILE_TOO_LARGE"
    case photoLimitReached = "PHOTO_LIMIT_REACHED"
    /// Change password: the current password is wrong (400, not 401, so it doesn't log out).
    case invalidCurrentPassword = "INVALID_CURRENT_PASSWORD"
    /// Reorder didn't list exactly the current photos: refetch and redo.
    case photoOrderMismatch = "PHOTO_ORDER_MISMATCH"
    /// Unlike: they liked you back first, so it's a match now (409).
    case alreadyMatched = "ALREADY_MATCHED"
    /// Save for later: Saved already holds 50 people (409).
    case savedLimitReached = "SAVED_LIMIT_REACHED"
    /// 403 from Discover: setup isn't finished. Go back to onboarding.
    case onboardingIncomplete = "ONBOARDING_INCOMPLETE"
    /// 429 on /auth/* (10 a minute per IP). Show the server's message; never auto-retry.
    case tooManyRequests = "TOO_MANY_REQUESTS"
    case badRequest = "BAD_REQUEST"
    case unauthorized = "UNAUTHORIZED"
    case forbidden = "FORBIDDEN"
    case notFound = "NOT_FOUND"
    case conflict = "CONFLICT"
    case internalError = "INTERNAL"
    case unknown

    init(from decoder: any Decoder) throws {
        let raw = try decoder.singleValueContainer().decode(String.self)
        self = APIErrorCode(rawValue: raw) ?? .unknown
    }

    /// Fallback for a body with no `code` (or no body at all).
    init(statusCode: Int) {
        switch statusCode {
        case 400: self = .badRequest
        case 401: self = .unauthorized
        case 403: self = .forbidden
        case 404: self = .notFound
        case 409: self = .conflict
        case 413: self = .fileTooLarge
        case 415: self = .unsupportedPhoto
        case 429: self = .tooManyRequests
        case 500...: self = .internalError
        default: self = .unknown
        }
    }
}
