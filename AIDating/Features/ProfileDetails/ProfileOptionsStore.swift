import Observation

/// `GET /profile-options`, loaded once per launch and shared: the detail pickers need the
/// choices, and every profile view needs the labels for the keys it shows.
@Observable
final class ProfileOptionsStore {
    private(set) var options: ProfileOptions?
    private let service: any ProfileOptionsService
    private var isLoading = false

    init(service: any ProfileOptionsService) {
        self.service = service
    }

    func loadIfNeeded() async {
        guard options == nil, !isLoading else { return }
        isLoading = true
        defer { isLoading = false }
        options = try? await service.fetchOptions()
    }

    func fetchPerson(_ userId: String) async throws -> PersonCard {
        try await service.fetchPerson(userId)
    }
}
