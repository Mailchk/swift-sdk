import Foundation

// MARK: - MailchkError

/// Base error type for all Mailchk SDK errors
public enum MailchkError: Error, Equatable, LocalizedError {
    /// Invalid API key or authentication failed
    case authenticationFailed(message: String)
    
    /// Rate limit exceeded
    case rateLimitExceeded(retryAfter: TimeInterval?, message: String)
    
    /// Request validation failed (invalid email format, etc.)
    case validationFailed(message: String)
    
    /// Server error (5xx responses)
    case serverError(statusCode: Int, message: String)
    
    /// Network error (connection issues, timeouts)
    case networkError(underlying: Error)
    
    /// Invalid configuration (missing API key, invalid URL)
    case configurationError(message: String)
    
    /// JSON parsing failed
    case decodingError(underlying: Error)
    
    /// Invalid HTTP response
    case invalidResponse(message: String)
    
    /// Unknown error
    case unknown(message: String)
    
    // MARK: - LocalizedError
    
    public var errorDescription: String? {
        switch self {
        case .authenticationFailed(let message):
            return "Authentication failed: \(message)"
        case .rateLimitExceeded(_, let message):
            return "Rate limit exceeded: \(message)"
        case .validationFailed(let message):
            return "Validation failed: \(message)"
        case .serverError(let statusCode, let message):
            return "Server error (\(statusCode)): \(message)"
        case .networkError(let underlying):
            return "Network error: \(underlying.localizedDescription)"
        case .configurationError(let message):
            return "Configuration error: \(message)"
        case .decodingError(let underlying):
            return "Failed to parse response: \(underlying.localizedDescription)"
        case .invalidResponse(let message):
            return "Invalid response: \(message)"
        case .unknown(let message):
            return "Unknown error: \(message)"
        }
    }
    
    public var failureReason: String? {
        switch self {
        case .authenticationFailed:
            return "The API key is invalid or missing"
        case .rateLimitExceeded:
            return "Too many requests have been made"
        case .validationFailed:
            return "The request parameters are invalid"
        case .serverError:
            return "The Mailchk service encountered an error"
        case .networkError:
            return "Network connectivity issue"
        case .configurationError:
            return "The SDK is not properly configured"
        case .decodingError:
            return "The server response could not be parsed"
        case .invalidResponse:
            return "The server returned an unexpected response"
        case .unknown:
            return "An unexpected error occurred"
        }
    }
    
    public var recoverySuggestion: String? {
        switch self {
        case .authenticationFailed:
            return "Check that your API key is correct and valid"
        case .rateLimitExceeded(let retryAfter, _):
            if let retryAfter = retryAfter {
                return "Wait \(Int(retryAfter)) seconds before trying again"
            } else {
                return "Wait a moment before trying again"
            }
        case .validationFailed:
            return "Check that the email address format is valid"
        case .serverError:
            return "Try again later or contact support if the issue persists"
        case .networkError:
            return "Check your internet connection and try again"
        case .configurationError:
            return "Ensure the API key is set and the base URL is correct"
        case .decodingError:
            return "Try again or contact support if the issue persists"
        case .invalidResponse:
            return "Try again or contact support if the issue persists"
        case .unknown:
            return "Try again or contact support if the issue persists"
        }
    }
}

// MARK: - MailchkError Extensions

public extension MailchkError {
    /// Whether this is a temporary error that might succeed on retry
    var isRetryable: Bool {
        switch self {
        case .rateLimitExceeded, .serverError, .networkError:
            return true
        case .authenticationFailed, .validationFailed, .configurationError, .decodingError, .invalidResponse, .unknown:
            return false
        }
    }
    
    /// Suggested retry delay in seconds (nil if not retryable)
    var retryDelay: TimeInterval? {
        switch self {
        case .rateLimitExceeded(let retryAfter, _):
            return retryAfter ?? 60.0
        case .serverError:
            return 5.0
        case .networkError:
            return 2.0
        default:
            return nil
        }
    }
    
    /// Whether this error should be reported to analytics/crash reporting
    var shouldReport: Bool {
        switch self {
        case .authenticationFailed, .validationFailed, .configurationError:
            return false // User/config errors
        case .rateLimitExceeded, .serverError, .networkError, .decodingError, .invalidResponse, .unknown:
            return true // Service/unexpected errors
        }
    }
}

// MARK: - HTTP Error Handling

internal extension MailchkError {
    /// Create appropriate error from HTTP response
    static func from(httpResponse: HTTPURLResponse, data: Data?) -> MailchkError {
        let statusCode = httpResponse.statusCode
        var message = HTTPURLResponse.localizedString(forStatusCode: statusCode)
        
        // Try to extract error message from response body
        if let data = data,
           let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any],
           let errorMessage = json["error"] as? String ?? json["message"] as? String {
            message = errorMessage
        }
        
        switch statusCode {
        case 401:
            return .authenticationFailed(message: message)
        case 429:
            let retryAfter = parseRetryAfter(from: httpResponse)
            return .rateLimitExceeded(retryAfter: retryAfter, message: message)
        case 400:
            return .validationFailed(message: message)
        case 500...599:
            return .serverError(statusCode: statusCode, message: message)
        default:
            return .invalidResponse(message: "HTTP \(statusCode): \(message)")
        }
    }
    
    /// Parse Retry-After header
    private static func parseRetryAfter(from response: HTTPURLResponse) -> TimeInterval? {
        guard let retryAfterString = response.value(forHTTPHeaderField: "Retry-After") else {
            return nil
        }
        
        // Try parsing as seconds
        if let seconds = Double(retryAfterString) {
            return seconds
        }
        
        // Try parsing as HTTP date
        let formatter = DateFormatter()
        formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
        if let date = formatter.date(from: retryAfterString) {
            return date.timeIntervalSinceNow
        }
        
        return nil
    }
}