import XCTest
@testable import Mailchk

final class ErrorsTests: XCTestCase {
    
    // MARK: - Error Description Tests
    
    func testMailchkError_ErrorDescription() {
        let authError = MailchkError.authenticationFailed(message: "Invalid API key")
        let rateLimitError = MailchkError.rateLimitExceeded(retryAfter: 60, message: "Too many requests")
        let validationError = MailchkError.validationFailed(message: "Invalid email format")
        let serverError = MailchkError.serverError(statusCode: 500, message: "Internal error")
        let networkError = MailchkError.networkError(underlying: URLError(.notConnectedToInternet))
        let configError = MailchkError.configurationError(message: "Missing API key")
        let decodingError = MailchkError.decodingError(underlying: NSError(domain: "test", code: 1))
        let invalidResponseError = MailchkError.invalidResponse(message: "Unexpected response")
        let unknownError = MailchkError.unknown(message: "Something went wrong")
        
        XCTAssertTrue(authError.errorDescription?.contains("Authentication failed") == true)
        XCTAssertTrue(rateLimitError.errorDescription?.contains("Rate limit exceeded") == true)
        XCTAssertTrue(validationError.errorDescription?.contains("Validation failed") == true)
        XCTAssertTrue(serverError.errorDescription?.contains("Server error (500)") == true)
        XCTAssertTrue(networkError.errorDescription?.contains("Network error") == true)
        XCTAssertTrue(configError.errorDescription?.contains("Configuration error") == true)
        XCTAssertTrue(decodingError.errorDescription?.contains("Failed to parse response") == true)
        XCTAssertTrue(invalidResponseError.errorDescription?.contains("Invalid response") == true)
        XCTAssertTrue(unknownError.errorDescription?.contains("Unknown error") == true)
    }
    
    func testMailchkError_FailureReason() {
        let authError = MailchkError.authenticationFailed(message: "Invalid API key")
        let rateLimitError = MailchkError.rateLimitExceeded(retryAfter: 60, message: "Too many requests")
        let validationError = MailchkError.validationFailed(message: "Invalid email format")
        
        XCTAssertEqual(authError.failureReason, "The API key is invalid or missing")
        XCTAssertEqual(rateLimitError.failureReason, "Too many requests have been made")
        XCTAssertEqual(validationError.failureReason, "The request parameters are invalid")
    }
    
    func testMailchkError_RecoverySuggestion() {
        let authError = MailchkError.authenticationFailed(message: "Invalid API key")
        let rateLimitError = MailchkError.rateLimitExceeded(retryAfter: 30, message: "Too many requests")
        let rateLimitErrorNoRetryAfter = MailchkError.rateLimitExceeded(retryAfter: nil, message: "Too many requests")
        
        XCTAssertTrue(authError.recoverySuggestion?.contains("Check that your API key") == true)
        XCTAssertTrue(rateLimitError.recoverySuggestion?.contains("Wait 30 seconds") == true)
        XCTAssertTrue(rateLimitErrorNoRetryAfter.recoverySuggestion?.contains("Wait a moment") == true)
    }
    
    // MARK: - Error Properties Tests
    
    func testMailchkError_IsRetryable() {
        let retryableErrors: [MailchkError] = [
            .rateLimitExceeded(retryAfter: 60, message: "Rate limited"),
            .serverError(statusCode: 500, message: "Server error"),
            .networkError(underlying: URLError(.notConnectedToInternet))
        ]
        
        let nonRetryableErrors: [MailchkError] = [
            .authenticationFailed(message: "Invalid API key"),
            .validationFailed(message: "Invalid email"),
            .configurationError(message: "Missing config"),
            .decodingError(underlying: NSError(domain: "test", code: 1)),
            .invalidResponse(message: "Invalid response"),
            .unknown(message: "Unknown error")
        ]
        
        for error in retryableErrors {
            XCTAssertTrue(error.isRetryable, "Expected \(error) to be retryable")
        }
        
        for error in nonRetryableErrors {
            XCTAssertFalse(error.isRetryable, "Expected \(error) to not be retryable")
        }
    }
    
    func testMailchkError_RetryDelay() {
        let rateLimitWithRetryAfter = MailchkError.rateLimitExceeded(retryAfter: 120, message: "Rate limited")
        let rateLimitWithoutRetryAfter = MailchkError.rateLimitExceeded(retryAfter: nil, message: "Rate limited")
        let serverError = MailchkError.serverError(statusCode: 500, message: "Server error")
        let networkError = MailchkError.networkError(underlying: URLError(.notConnectedToInternet))
        let authError = MailchkError.authenticationFailed(message: "Invalid API key")
        
        XCTAssertEqual(rateLimitWithRetryAfter.retryDelay, 120)
        XCTAssertEqual(rateLimitWithoutRetryAfter.retryDelay, 60)
        XCTAssertEqual(serverError.retryDelay, 5.0)
        XCTAssertEqual(networkError.retryDelay, 2.0)
        XCTAssertNil(authError.retryDelay)
    }
    
    func testMailchkError_ShouldReport() {
        let userErrors: [MailchkError] = [
            .authenticationFailed(message: "Invalid API key"),
            .validationFailed(message: "Invalid email"),
            .configurationError(message: "Missing config")
        ]
        
        let serviceErrors: [MailchkError] = [
            .rateLimitExceeded(retryAfter: 60, message: "Rate limited"),
            .serverError(statusCode: 500, message: "Server error"),
            .networkError(underlying: URLError(.notConnectedToInternet)),
            .decodingError(underlying: NSError(domain: "test", code: 1)),
            .invalidResponse(message: "Invalid response"),
            .unknown(message: "Unknown error")
        ]
        
        for error in userErrors {
            XCTAssertFalse(error.shouldReport, "Expected \(error) to not be reported")
        }
        
        for error in serviceErrors {
            XCTAssertTrue(error.shouldReport, "Expected \(error) to be reported")
        }
    }
    
    // MARK: - HTTP Error Creation Tests
    
    func testMailchkError_FromHTTPResponse_401() {
        let response = HTTPURLResponse(
            url: URL(string: "https://api.test.com")!,
            statusCode: 401,
            httpVersion: nil,
            headerFields: nil
        )!
        
        let error = MailchkError.from(httpResponse: response, data: nil)
        
        guard case .authenticationFailed = error else {
            XCTFail("Expected authenticationFailed error")
            return
        }
    }
    
    func testMailchkError_FromHTTPResponse_429_WithRetryAfter() {
        let response = HTTPURLResponse(
            url: URL(string: "https://api.test.com")!,
            statusCode: 429,
            httpVersion: nil,
            headerFields: ["Retry-After": "120"]
        )!
        
        let error = MailchkError.from(httpResponse: response, data: nil)
        
        guard case .rateLimitExceeded(let retryAfter, _) = error else {
            XCTFail("Expected rateLimitExceeded error")
            return
        }
        
        XCTAssertEqual(retryAfter, 120)
    }
    
    func testMailchkError_FromHTTPResponse_400() {
        let response = HTTPURLResponse(
            url: URL(string: "https://api.test.com")!,
            statusCode: 400,
            httpVersion: nil,
            headerFields: nil
        )!
        
        let error = MailchkError.from(httpResponse: response, data: nil)
        
        guard case .validationFailed = error else {
            XCTFail("Expected validationFailed error")
            return
        }
    }
    
    func testMailchkError_FromHTTPResponse_500() {
        let response = HTTPURLResponse(
            url: URL(string: "https://api.test.com")!,
            statusCode: 500,
            httpVersion: nil,
            headerFields: nil
        )!
        
        let error = MailchkError.from(httpResponse: response, data: nil)
        
        guard case .serverError(let statusCode, _) = error else {
            XCTFail("Expected serverError")
            return
        }
        
        XCTAssertEqual(statusCode, 500)
    }
    
    func testMailchkError_FromHTTPResponse_WithErrorMessageInBody() {
        let response = HTTPURLResponse(
            url: URL(string: "https://api.test.com")!,
            statusCode: 400,
            httpVersion: nil,
            headerFields: nil
        )!
        
        let errorData = """
        {
            "error": "Invalid email format provided"
        }
        """.data(using: .utf8)!
        
        let error = MailchkError.from(httpResponse: response, data: errorData)
        
        guard case .validationFailed(let message) = error else {
            XCTFail("Expected validationFailed error")
            return
        }
        
        XCTAssertEqual(message, "Invalid email format provided")
    }
    
    func testMailchkError_FromHTTPResponse_UnknownStatusCode() {
        let response = HTTPURLResponse(
            url: URL(string: "https://api.test.com")!,
            statusCode: 418, // I'm a teapot
            httpVersion: nil,
            headerFields: nil
        )!
        
        let error = MailchkError.from(httpResponse: response, data: nil)
        
        guard case .invalidResponse(let message) = error else {
            XCTFail("Expected invalidResponse error")
            return
        }
        
        XCTAssertTrue(message.contains("418"))
    }
    
    // MARK: - Equatable Tests
    
    func testMailchkError_Equatable() {
        let authError1 = MailchkError.authenticationFailed(message: "Invalid API key")
        let authError2 = MailchkError.authenticationFailed(message: "Invalid API key")
        let authError3 = MailchkError.authenticationFailed(message: "Different message")
        let validationError = MailchkError.validationFailed(message: "Invalid email")
        
        XCTAssertEqual(authError1, authError2)
        XCTAssertNotEqual(authError1, authError3)
        XCTAssertNotEqual(authError1, validationError)
    }
}