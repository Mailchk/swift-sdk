import XCTest
@testable import Mailchk

final class ErrorsTests: XCTestCase {

    // MARK: - MailchkException Base

    func testMailchkException_MessageAndDescription() {
        let e = MailchkException(message: "Something went wrong")
        XCTAssertEqual(e.message, "Something went wrong")
        XCTAssertEqual(e.errorDescription, "Something went wrong")
        XCTAssertEqual(e.description, "Something went wrong")
    }

    // MARK: - AuthenticationException

    func testAuthenticationException_IsMailchkException() {
        let e = AuthenticationException(message: "Invalid API key")
        XCTAssertTrue(e is MailchkException)
        XCTAssertEqual(e.message, "Invalid API key")
    }

    // MARK: - RateLimitException

    func testRateLimitException_WithRetryAfter() {
        let e = RateLimitException(message: "Too many requests", retryAfter: 60)
        XCTAssertTrue(e is MailchkException)
        XCTAssertEqual(e.retryAfter, 60)
        XCTAssertEqual(e.message, "Too many requests")
    }

    func testRateLimitException_WithoutRetryAfter() {
        let e = RateLimitException(message: "Rate limited", retryAfter: nil)
        XCTAssertNil(e.retryAfter)
    }

    // MARK: - ValidationException

    func testValidationException_WithCode() {
        let e = ValidationException(message: "Bad email", code: "invalid_email")
        XCTAssertTrue(e is MailchkException)
        XCTAssertEqual(e.message, "Bad email")
        XCTAssertEqual(e.code, "invalid_email")
    }

    func testValidationException_WithoutCode() {
        let e = ValidationException(message: "Validation failed", code: nil)
        XCTAssertNil(e.code)
    }

    // MARK: - ApiException

    func testApiException_CarriesStatusCode() {
        let e = ApiException(message: "Internal Server Error", statusCode: 500)
        XCTAssertTrue(e is MailchkException)
        XCTAssertEqual(e.statusCode, 500)
        XCTAssertEqual(e.message, "Internal Server Error")
    }

    // MARK: - NetworkException

    func testNetworkException_WrapsUnderlyingError() {
        let underlying = URLError(.notConnectedToInternet)
        let e = NetworkException(underlying: underlying)
        XCTAssertTrue(e is MailchkException)
        XCTAssertEqual((e.underlying as? URLError)?.code, .notConnectedToInternet)
    }

    // MARK: - ConfigurationException

    func testConfigurationException_IsMailchkException() {
        let e = ConfigurationException(message: "API key cannot be empty")
        XCTAssertTrue(e is MailchkException)
        XCTAssertEqual(e.message, "API key cannot be empty")
    }

    // MARK: - makeMailchkError factory

    func testFactory_401_ReturnsAuthenticationException() {
        let response = HTTPURLResponse(
            url: URL(string: "https://api.test.com")!,
            statusCode: 401, httpVersion: nil, headerFields: nil)!
        let error = makeMailchkError(from: response, data: nil)
        XCTAssertTrue(error is AuthenticationException)
    }

    func testFactory_429_WithRetryAfterHeader_ReturnsRateLimitExceptionWithSeconds() {
        let response = HTTPURLResponse(
            url: URL(string: "https://api.test.com")!,
            statusCode: 429, httpVersion: nil,
            headerFields: ["Retry-After": "120"])!
        let error = makeMailchkError(from: response, data: nil)
        let rle = error as! RateLimitException
        XCTAssertEqual(rle.retryAfter, 120)
    }

    func testFactory_429_NoRetryAfterHeader_RetryAfterIsNil() {
        let response = HTTPURLResponse(
            url: URL(string: "https://api.test.com")!,
            statusCode: 429, httpVersion: nil, headerFields: nil)!
        let error = makeMailchkError(from: response, data: nil)
        let rle = error as! RateLimitException
        XCTAssertNil(rle.retryAfter)
    }

    func testFactory_400_WithMessageAndCode_PopulatesFields() {
        let response = HTTPURLResponse(
            url: URL(string: "https://api.test.com")!,
            statusCode: 400, httpVersion: nil, headerFields: nil)!
        let body = #"{"message":"Invalid format","code":"bad_email"}"#.data(using: .utf8)
        let error = makeMailchkError(from: response, data: body)
        let ve = error as! ValidationException
        XCTAssertEqual(ve.message, "Invalid format")
        XCTAssertEqual(ve.code, "bad_email")
    }

    func testFactory_400_WithNoBody_UsesDefaultMessage() {
        let response = HTTPURLResponse(
            url: URL(string: "https://api.test.com")!,
            statusCode: 400, httpVersion: nil, headerFields: nil)!
        let error = makeMailchkError(from: response, data: nil)
        XCTAssertTrue(error is ValidationException)
    }

    func testFactory_500_ReturnsApiException() {
        let response = HTTPURLResponse(
            url: URL(string: "https://api.test.com")!,
            statusCode: 500, httpVersion: nil, headerFields: nil)!
        let error = makeMailchkError(from: response, data: nil)
        let ae = error as! ApiException
        XCTAssertEqual(ae.statusCode, 500)
    }

    func testFactory_503_ReturnsApiException() {
        let response = HTTPURLResponse(
            url: URL(string: "https://api.test.com")!,
            statusCode: 503, httpVersion: nil, headerFields: nil)!
        let error = makeMailchkError(from: response, data: nil)
        let ae = error as! ApiException
        XCTAssertEqual(ae.statusCode, 503)
    }

    func testFactory_UnknownStatusCode_ReturnsBaseMailchkException() {
        let response = HTTPURLResponse(
            url: URL(string: "https://api.test.com")!,
            statusCode: 418, httpVersion: nil, headerFields: nil)!
        let error = makeMailchkError(from: response, data: nil)
        // Not a subclass — just base MailchkException
        XCTAssertFalse(error is AuthenticationException)
        XCTAssertFalse(error is RateLimitException)
        XCTAssertFalse(error is ValidationException)
        XCTAssertFalse(error is ApiException)
        XCTAssertTrue(error.message.contains("418"))
    }
}
