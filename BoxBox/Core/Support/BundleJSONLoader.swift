import Foundation

struct BundleJSONLoader {
    private let decoder: JSONDecoder

    init() {
        decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
    }

    func load<T: Decodable>(_ type: T.Type, resource: String, bundle: Bundle = .main) throws -> T {
        guard let url = bundle.url(forResource: resource, withExtension: "json") else {
            throw LoaderError.missingResource(resource)
        }

        do {
            let data = try Data(contentsOf: url)
            return try decoder.decode(T.self, from: data)
        } catch {
            throw LoaderError.failedDecoding(resource, error)
        }
    }
}

enum LoaderError: LocalizedError {
    case missingResource(String)
    case failedDecoding(String, Error)

    var errorDescription: String? {
        switch self {
        case .missingResource(let resource):
            return "Missing bundled resource: \(resource).json"
        case .failedDecoding(let resource, let error):
            return "Failed to decode \(resource).json: \(error.localizedDescription)"
        }
    }
}
