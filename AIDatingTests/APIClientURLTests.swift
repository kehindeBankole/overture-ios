import Foundation
import Testing
@testable import AIDating

struct APIClientURLTests {
    private let client = APIClient(baseURL: URL(string: "http://host.local:3000")!)

    @Test func plainPath() {
        #expect(client.url(for: "discover/saved").absoluteString == "http://host.local:3000/discover/saved")
    }

    @Test func queryIsNotEscapedIntoThePath() {
        #expect(client.url(for: "discover/likes?limit=30&before=abc%3D").absoluteString
                == "http://host.local:3000/discover/likes?limit=30&before=abc%3D")
    }
}
