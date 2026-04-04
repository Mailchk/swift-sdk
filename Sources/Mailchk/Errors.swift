import Foundation

// MARK: - MailchkException (base)

/// Base error type for all Mailchk SDK errors.
public class MailchkException: Error, LocalizedError, CustomStringConvertible {
    /// Human-readable error message.
    public let message: String

    init(message: String) {
        self.message = message
    }

    public var errorDescription: String? { message }
    public var description: String { message }
}

// MARK: - AuthenticationException

/// Thrown when the API key is invalid or missing (HTTP 401).
public final class AuthenticationException: MailchkException {
    public override init(message: String) {
        super.init(message: message)
    }
}

// MARK: - RateLimitException

/// Thrown when the rate limit is exceeded (HTTP 429).
public final class RateLimitException: MailchkException {
    /// Seconds to wait before retrying, parsed from the Retry-After response header.
    public let retryAfter: Int?

    public init(message: String, retryAfter: Int?) {
        self.retryAfter = retryAfter
        super.init(message: message)
    }
}

// MARK: - ValidationException

/// Thrown for HTTP 400 Bad Request responses.
public final class ValidationException: MailchkException {
    /// Error code returned in the API response body, if present.
    public let code: String?

    public init(message: String, code: String?) {
        self.code = code
        super.init(message: message)
    }
}

// MARK: - ApiException

/// Thrown for HTTP 5xx server error responses.
public final class ApiException: MailchkException {
    /// HTTP status code returned by the server.
    public let statusCode: Int

    public init(message: String, statusCode: Int) {
        self.statusCode = statusCode
        super.init(message: message)
    }
}

// MARK: - NetworkException

/// Thrown when a network or connectivity error occurs.
public final class NetworkException: MailchkException {
    /// The underlying system error.
    public let underlying: Error

    public init(underlying: Error) {
        self.underlying = underlying
        super.init(message: underlying.localizedDescription)
    }
}

// MARK: - ConfigurationException

/// Thrown when the client is misconfigured (e.g. missing or empty API key).
public final class ConfigurationException: MailchkException {
    public override init(message: String) {
        super.init(message: message)
    }
}

// MARK: - HTTP Error Factory

/// Build the appropriate MailchkException from an HTTP error response.
internal func makeMailchkError(from httpResponse: HTTPURLResponse, data: Data?) -> MailchkException {
    let statusCode = httpResponse.statusCode
    var message = HTTPURLResponse.localizedString(forStatusCode: statusCode)
    var code: String?

    if let data = data,
       let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] {
        if let m = json["message"] as? String { message = m }
        if let c = json["code"] as? String { code = c }
    }

    switch statusCode {
    case 401:
        return AuthenticationException(message: message)
    case 429:
        let retryAfter = parseRetryAfterAsInt(from: httpResponse)
        return RateLimitException(message: message, retryAfter: retryAfter)
    case 400:
        return ValidationException(message: message, code: code)
    case 500...599:
        return ApiException(message: message, statusCode: statusCode)
    default:
        return MailchkException(message: "Unexpected HTTP \(statusCode): \(message)")
    }
}

/// Parse the Retry-After header as an integer number of seconds.
private func parseRetryAfterAsInt(from response: HTTPURLResponse) -> Int? {
    guard let value = response.value(forHTTPHeaderField: "Retry-After") else { return nil }
    return Int(value)
}
