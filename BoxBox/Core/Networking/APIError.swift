import Foundation

struct APIErrorPayload: Decodable {
    struct Details: Decodable {
        let code: String
        let message: String
    }

    let error: Details?
    let message: String?
}

struct APIRequestError: LocalizedError {
    let statusCode: Int
    let message: String

    var errorDescription: String? {
        message
    }
}
