import Foundation

enum APIHTTPMethod: String {
    case get = "GET"
    case post = "POST"
}

struct APIEndpoint {
    let path: String
    var method: APIHTTPMethod = .get
    var queryItems: [URLQueryItem] = []
    var body: Data? = nil

    func url(baseURL: URL) -> URL? {
        var components = URLComponents(url: baseURL.appendingPathComponent(path), resolvingAgainstBaseURL: false)
        components?.queryItems = queryItems.isEmpty ? nil : queryItems
        return components?.url
    }
}

protocol APIClient {
    func request<T: Decodable>(_ endpoint: APIEndpoint) async throws -> T
}

struct URLSessionAPIClient: APIClient {
    let baseURL: URL
    let session: URLSession = .shared
    private let decoder: JSONDecoder

    init(baseURL: URL) {
        self.baseURL = baseURL
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        self.decoder = decoder
    }

    func request<T: Decodable>(_ endpoint: APIEndpoint) async throws -> T {
        guard let url = endpoint.url(baseURL: baseURL) else {
            throw URLError(.badURL)
        }

        var request = URLRequest(url: url)
        request.httpMethod = endpoint.method.rawValue
        request.httpBody = endpoint.body

        if endpoint.body != nil {
            request.setValue("application/json", forHTTPHeaderField: "Content-Type")
            request.setValue("application/json", forHTTPHeaderField: "Accept")
        }

        let (data, response) = try await session.data(for: request)

        guard let httpResponse = response as? HTTPURLResponse else {
            throw URLError(.badServerResponse)
        }

        guard 200 ..< 300 ~= httpResponse.statusCode else {
            let payload = try? decoder.decode(APIErrorPayload.self, from: data)
            let message =
                payload?.error?.message ??
                payload?.message ??
                HTTPURLResponse.localizedString(forStatusCode: httpResponse.statusCode)

            throw APIRequestError(statusCode: httpResponse.statusCode, message: message)
        }

        return try decoder.decode(T.self, from: data)
    }
}
