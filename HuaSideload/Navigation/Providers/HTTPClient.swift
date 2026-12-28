import Foundation

struct HTTPResult {
    let data: Data
    let status: Int
    let url: URL?
}

protocol HTTPClient {
    func send(_ request: URLRequest) async throws -> HTTPResult
}

final class URLSessionHTTPClient: HTTPClient {
    private let session: URLSession

    init() {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 10
        configuration.timeoutIntervalForResource = 20
        configuration.waitsForConnectivity = false
        session = URLSession(configuration: configuration)
    }

    func send(_ request: URLRequest) async throws -> HTTPResult {
        do {
            let (data, response) = try await session.data(for: request)
            guard let http = response as? HTTPURLResponse else {
                throw NavigationError.invalidResponse
            }
            return HTTPResult(data: data, status: http.statusCode, url: http.url)
        } catch let error as URLError {
            if error.code == .cancelled {
                throw CancellationError()
            }
            throw NavigationError.offline
        }
    }
}
