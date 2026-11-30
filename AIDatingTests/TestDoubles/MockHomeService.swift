import Foundation
@testable import AIDating

actor MockHomeService: HomeService {
    private var result: Result<HomeData, any Error>
    private(set) var fetchCount = 0

    init(_ result: Result<HomeData, any Error>) {
        self.result = result
    }

    func set(_ result: Result<HomeData, any Error>) {
        self.result = result
    }

    func fetchHome() async throws -> HomeData {
        fetchCount += 1
        return try result.get()
    }
}
