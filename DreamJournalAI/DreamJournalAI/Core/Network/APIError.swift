import Foundation

enum APIError: LocalizedError {
    case invalidURL
    case invalidResponse
    case httpError(statusCode: Int, message: String?)
    case decodingError(Error)
    case networkUnavailable
    case unauthorized
    case rateLimited(retryAfter: TimeInterval?)
    case serverError
    case timeout
    case unknown(Error?)

    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Invalid request URL"
        case .invalidResponse:
            return "Invalid response from server"
        case .httpError(let statusCode, let message):
            return message ?? "Server returned status code \(statusCode)"
        case .decodingError(let error):
            return "Failed to process response: \(error.localizedDescription)"
        case .networkUnavailable:
            return "No internet connection. Please check your network settings."
        case .unauthorized:
            return "Invalid API key. Please check your settings."
        case .rateLimited(let retryAfter):
            if let seconds = retryAfter {
                return "Too many requests. Please try again in \(Int(seconds)) seconds."
            }
            return "Too many requests. Please try again later."
        case .serverError:
            return "Server error. Please try again later."
        case .timeout:
            return "Request timed out. Please try again."
        case .unknown(let error):
            return error?.localizedDescription ?? "An unknown error occurred"
        }
    }

    var isRetryable: Bool {
        switch self {
        case .networkUnavailable, .rateLimited, .serverError, .timeout:
            return true
        case .httpError(let statusCode, _):
            return statusCode >= 500 || statusCode == 429
        default:
            return false
        }
    }
}
