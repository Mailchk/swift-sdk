import XCTest
@testable import Mailchk

// MARK: - MockURLProtocol

/// URLProtocol subclass that intercepts all requests and returns a configured response.
final class MockURLProtocol: URLProtocol {
    /// Set this before each test to provide the response for that test.
    static var requestHandler: ((URLRequest) throws -> (HTTPURLResponse, Data))?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        guard let handler = MockURLProtocol.requestHandler else {
            client?.urlProtocol(self, didFailWithError: URLError(.unknown))
            return
        }
        do {
            let (response, data) = try handler(request)
            client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed)
            client?.urlProtocol(self, didLoad: data)
            client?.urlProtocolDidFinishLoading(self)
        } catch {
            client?.urlProtocol(self, didFailWithError: error)
        }
    }

    override func stopLoading() {}
}

// MARK: - Helpers

private func makeSession() -> URLSession {
    let config = URLSessionConfiguration.ephemeral
    config.protocolClasses = [MockURLProtocol.self]
    return URLSession(configuration: config)
}

private func makeClient() throws -> MailchkClient {
    let config = MailchkConfiguration(apiKey: "test-key", baseURL: "https://api.test.mailchk.io/v1")
    return try MailchkClient(configuration: config, session: makeSession())
}

private func mockResponse(statusCode: Int, body: String, headers: [String: String] = [:]) -> (HTTPURLResponse, Data) {
    let url = URL(string: "https://api.test.mailchk.io/v1")!
    var allHeaders = headers
    allHeaders["Content-Type"] = "application/json"
    let response = HTTPURLResponse(url: url, statusCode: statusCode, httpVersion: nil, headerFields: allHeaders)!
    return (response, body.data(using: .utf8)!)
}

private let validResultJSON = """
{
  "email": "user@example.com",
  "domain": "example.com",
  "valid": true,
  "disposable": false,
  "scam_domain": false,
  "mx_exists": true,
  "mx_records": [{"exchange": "mail.example.com", "priority": 10}],
  "blacklisted_mx": false,
  "free_email": false,
  "did_you_mean": null,
  "risk_score": "low",
  "risk_factors": [],
  "reason": null,
  "email_provider": "Example",
  "deliverability_score": 90,
  "spf": "pass",
  "dmarc": "pass",
  "normalized_email": "user@example.com",
  "is_aliased": false,
  "alias_type": null
}
"""

private let disposableResultJSON = """
{
  "email": "temp@mailinator.com",
  "domain": "mailinator.com",
  "valid": true,
  "disposable": true,
  "scam_domain": false,
  "mx_exists": true,
  "blacklisted_mx": false,
  "free_email": true,
  "did_you_mean": null,
  "risk_score": "high",
  "risk_factors": ["disposable_provider"],
  "reason": null,
  "email_provider": "Mailinator",
  "deliverability_score": 20,
  "spf": "none",
  "dmarc": "none",
  "normalized_email": "temp@mailinator.com",
  "is_aliased": false,
  "alias_type": null
}
"""

// MARK: - MailchkClientTests

final class MailchkClientTests: XCTestCase {

    // MARK: - Configuration / Initialization

    func testInit_WithValidAPIKey_Succeeds() throws {
        let config = MailchkConfiguration(apiKey: "valid-key")
        let client = try MailchkClient(configuration: config)
        XCTAssertEqual(client.configuration.apiKey, "valid-key")
        XCTAssertEqual(client.configuration.baseURL, "https://api.mailchk.io/v1")
        XCTAssertEqual(client.configuration.timeout, 30.0)
    }

    func testInit_WithEmptyAPIKey_ThrowsConfigurationException() {
        XCTAssertThrowsError(try MailchkClient(apiKey: "")) { error in
            XCTAssertTrue(error is ConfigurationException, "Expected ConfigurationException, got \(type(of: error))")
        }
    }

    func testInit_WithWhitespaceAPIKey_ThrowsConfigurationException() {
        XCTAssertThrowsError(try MailchkClient(apiKey: "   ")) { error in
            XCTAssertTrue(error is ConfigurationException)
        }
    }

    func testInit_WithConvenienceInit_UsesDefaultConfiguration() throws {
        let client = try MailchkClient(apiKey: "my-key")
        XCTAssertEqual(client.configuration.apiKey, "my-key")
        XCTAssertEqual(client.configuration.baseURL, "https://api.mailchk.io/v1")
    }

    func testBuilder_WithValidValues_CreatesClient() throws {
        let config = try MailchkConfigurationBuilder()
            .setAPIKey("builder-key")
            .setBaseURL("https://custom.api.com")
            .setTimeout(45.0)
            .build()
        XCTAssertEqual(config.apiKey, "builder-key")
        XCTAssertEqual(config.baseURL, "https://custom.api.com")
        XCTAssertEqual(config.timeout, 45.0)
    }

    func testBuilder_WithEmptyAPIKey_ThrowsConfigurationException() {
        XCTAssertThrowsError(try MailchkConfigurationBuilder().build()) { error in
            XCTAssertTrue(error is ConfigurationException)
        }
    }

    // MARK: - Email Format Validation

    func testValidateEmail_WithEmptyEmail_ThrowsValidationException() async {
        let client = try! makeClient()
        do {
            _ = try await client.validateEmail("")
            XCTFail("Expected ValidationException")
        } catch let e as ValidationException {
            XCTAssertTrue(e.message.lowercased().contains("empty"))
        } catch {
            XCTFail("Expected ValidationException, got \(error)")
        }
    }

    func testValidateEmail_WithWhitespaceEmail_ThrowsValidationException() async {
        let client = try! makeClient()
        do {
            _ = try await client.validateEmail("   ")
            XCTFail("Expected ValidationException")
        } catch let e as ValidationException {
            XCTAssertTrue(e.message.lowercased().contains("empty"))
        } catch {
            XCTFail("Expected ValidationException, got \(error)")
        }
    }

    func testValidateEmail_WithInvalidFormats_ThrowsValidationException() async {
        let client = try! makeClient()
        let invalids = ["not-an-email", "@example.com", "user@", "user.example.com", "user @example.com"]
        for email in invalids {
            do {
                _ = try await client.validateEmail(email)
                XCTFail("Expected ValidationException for: \(email)")
            } catch is ValidationException {
                // expected
            } catch {
                XCTFail("Expected ValidationException for \(email), got \(error)")
            }
        }
    }

    // MARK: - Successful Validation

    func testValidateEmail_SuccessfulResponse_ReturnsResult() async throws {
        MockURLProtocol.requestHandler = { request in
            // Verify method and header
            XCTAssertEqual(request.httpMethod, "GET")
            XCTAssertEqual(request.value(forHTTPHeaderField: "X-API-Key"), "test-key")
            XCTAssertTrue(request.url?.query?.contains("email=user%40example.com") == true)
            return mockResponse(statusCode: 200, body: validResultJSON)
        }

        let client = try makeClient()
        let result = try await client.validateEmail("user@example.com")

        XCTAssertEqual(result.email, "user@example.com")
        XCTAssertEqual(result.domain, "example.com")
        XCTAssertTrue(result.valid)
        XCTAssertFalse(result.disposable)
        XCTAssertEqual(result.riskScore, .low)
        XCTAssertEqual(result.deliverabilityScore, 90)
        XCTAssertEqual(result.spf, "pass")
        XCTAssertEqual(result.dmarc, "pass")
        XCTAssertEqual(result.mxRecords.count, 1)
        XCTAssertEqual(result.mxRecords.first?.exchange, "mail.example.com")
        XCTAssertEqual(result.mxRecords.first?.priority, 10)
    }

    func testValidateEmail_NormalizesEmailToLowercase() async throws {
        MockURLProtocol.requestHandler = { request in
            // Email should be lowercased and trimmed in the query
            XCTAssertTrue(request.url?.query?.contains("user%40example.com") == true)
            return mockResponse(statusCode: 200, body: validResultJSON)
        }
        let client = try makeClient()
        _ = try await client.validateEmail("  USER@Example.COM  ")
    }

    // MARK: - Disposable Email

    func testValidateEmail_DisposableEmail_ReturnsDisposableResult() async throws {
        MockURLProtocol.requestHandler = { _ in mockResponse(statusCode: 200, body: disposableResultJSON) }
        let client = try makeClient()
        let result = try await client.validateEmail("temp@mailinator.com")

        XCTAssertTrue(result.disposable)
        XCTAssertEqual(result.riskScore, .high)
        XCTAssertTrue(result.isHighRisk)
        XCTAssertFalse(result.isSafe)
    }

    // MARK: - MX Records (absent = empty list)

    func testValidateEmail_MxRecordsAbsent_ReturnsEmptyList() async throws {
        let json = """
        {
          "email": "a@b.com", "domain": "b.com", "valid": true, "disposable": false,
          "scam_domain": false, "mx_exists": false, "blacklisted_mx": false,
          "free_email": false, "risk_score": "low", "risk_factors": [],
          "deliverability_score": 0, "spf": "none", "dmarc": "none",
          "normalized_email": "a@b.com", "is_aliased": false
        }
        """
        MockURLProtocol.requestHandler = { _ in mockResponse(statusCode: 200, body: json) }
        let client = try makeClient()
        let result = try await client.validateEmail("a@b.com")
        XCTAssertEqual(result.mxRecords, [])
    }

    // MARK: - Bulk Validation

    func testValidateBulk_WithValidEmails_ComputesCountsFromResults() async throws {
        let bulkJSON = """
        {
          "results": [
            {
              "email": "a@example.com", "domain": "example.com", "valid": true, "disposable": false,
              "scam_domain": false, "mx_exists": true, "blacklisted_mx": false, "free_email": false,
              "risk_score": "low", "risk_factors": [], "deliverability_score": 80,
              "spf": "pass", "dmarc": "pass", "normalized_email": "a@example.com", "is_aliased": false
            },
            {
              "email": "b@temp.com", "domain": "temp.com", "valid": true, "disposable": true,
              "scam_domain": false, "mx_exists": true, "blacklisted_mx": false, "free_email": true,
              "risk_score": "high", "risk_factors": ["disposable_provider"], "deliverability_score": 15,
              "spf": "none", "dmarc": "none", "normalized_email": "b@temp.com", "is_aliased": false
            },
            {
              "email": "c@invalid.xyz", "domain": "invalid.xyz", "valid": false, "disposable": false,
              "scam_domain": false, "mx_exists": false, "blacklisted_mx": false, "free_email": false,
              "risk_score": "critical", "risk_factors": ["no_mx"], "deliverability_score": 0,
              "spf": "none", "dmarc": "none", "normalized_email": "c@invalid.xyz", "is_aliased": false
            }
          ]
        }
        """
        MockURLProtocol.requestHandler = { request in
            XCTAssertEqual(request.httpMethod, "POST")
            XCTAssertEqual(request.value(forHTTPHeaderField: "X-API-Key"), "test-key")
            return mockResponse(statusCode: 200, body: bulkJSON)
        }

        let client = try makeClient()
        let result = try await client.validateBulk(["a@example.com", "b@temp.com", "c@invalid.xyz"])

        XCTAssertEqual(result.total, 3)
        XCTAssertEqual(result.valid, 2)
        XCTAssertEqual(result.invalid, 1)
        XCTAssertEqual(result.disposable, 1)
        XCTAssertEqual(result.results.count, 3)
        XCTAssertEqual(result.validPercentage, 200.0 / 3.0, accuracy: 0.01)
        XCTAssertEqual(result.disposablePercentage, 100.0 / 3.0, accuracy: 0.01)
    }

    func testValidateBulk_EmptyList_ThrowsValidationException() async {
        let client = try! makeClient()
        do {
            _ = try await client.validateBulk([])
            XCTFail("Expected ValidationException")
        } catch is ValidationException { }
        catch { XCTFail("Expected ValidationException, got \(error)") }
    }

    func testValidateBulk_TooManyEmails_ThrowsValidationException() async {
        let client = try! makeClient()
        let emails = (1...101).map { "user\($0)@example.com" }
        do {
            _ = try await client.validateBulk(emails)
            XCTFail("Expected ValidationException")
        } catch let e as ValidationException {
            XCTAssertTrue(e.message.contains("100"))
        } catch { XCTFail("Expected ValidationException, got \(error)") }
    }

    func testValidateBulk_WithInvalidEmailInList_ThrowsValidationException() async {
        let client = try! makeClient()
        do {
            _ = try await client.validateBulk(["good@example.com", "not-valid", "also@good.com"])
            XCTFail("Expected ValidationException")
        } catch let e as ValidationException {
            XCTAssertTrue(e.message.contains("index 1"))
        } catch { XCTFail("Expected ValidationException, got \(error)") }
    }

    // MARK: - Error Handling: 401

    func testValidateEmail_401Response_ThrowsAuthenticationException() async throws {
        MockURLProtocol.requestHandler = { _ in
            mockResponse(statusCode: 401, body: #"{"message":"Invalid API key"}"#)
        }
        let client = try makeClient()
        do {
            _ = try await client.validateEmail("user@example.com")
            XCTFail("Expected AuthenticationException")
        } catch let e as AuthenticationException {
            XCTAssertTrue(e.message.contains("Invalid API key"))
        } catch { XCTFail("Expected AuthenticationException, got \(error)") }
    }

    // MARK: - Error Handling: 429

    func testValidateEmail_429Response_ThrowsRateLimitException() async throws {
        MockURLProtocol.requestHandler = { _ in
            mockResponse(statusCode: 429, body: #"{"message":"Too many requests"}"#, headers: ["Retry-After": "60"])
        }
        let client = try makeClient()
        do {
            _ = try await client.validateEmail("user@example.com")
            XCTFail("Expected RateLimitException")
        } catch let e as RateLimitException {
            XCTAssertEqual(e.retryAfter, 60)
        } catch { XCTFail("Expected RateLimitException, got \(error)") }
    }

    func testValidateEmail_429Response_NoRetryAfter_RetryAfterIsNil() async throws {
        MockURLProtocol.requestHandler = { _ in
            mockResponse(statusCode: 429, body: #"{"message":"Rate limited"}"#)
        }
        let client = try makeClient()
        do {
            _ = try await client.validateEmail("user@example.com")
            XCTFail("Expected RateLimitException")
        } catch let e as RateLimitException {
            XCTAssertNil(e.retryAfter)
        } catch { XCTFail("Expected RateLimitException, got \(error)") }
    }

    // MARK: - Error Handling: 400

    func testValidateEmail_400Response_ThrowsValidationException() async throws {
        MockURLProtocol.requestHandler = { _ in
            mockResponse(statusCode: 400, body: #"{"message":"Bad email","code":"invalid_email"}"#)
        }
        let client = try makeClient()
        do {
            _ = try await client.validateEmail("user@example.com")
            XCTFail("Expected ValidationException")
        } catch let e as ValidationException {
            XCTAssertEqual(e.message, "Bad email")
            XCTAssertEqual(e.code, "invalid_email")
        } catch { XCTFail("Expected ValidationException, got \(error)") }
    }

    // MARK: - Error Handling: 500

    func testValidateEmail_500Response_ThrowsApiException() async throws {
        MockURLProtocol.requestHandler = { _ in
            mockResponse(statusCode: 500, body: #"{"message":"Internal server error"}"#)
        }
        let client = try makeClient()
        do {
            _ = try await client.validateEmail("user@example.com")
            XCTFail("Expected ApiException")
        } catch let e as ApiException {
            XCTAssertEqual(e.statusCode, 500)
        } catch { XCTFail("Expected ApiException, got \(error)") }
    }

    // MARK: - Async / Completion Handler Variant

    func testValidateEmailCompletion_Success_CallsCompletionWithResult() async throws {
        MockURLProtocol.requestHandler = { _ in mockResponse(statusCode: 200, body: validResultJSON) }
        let client = try makeClient()

        let expectation = XCTestExpectation(description: "completion called")
        client.validateEmail("user@example.com") { result in
            switch result {
            case .success(let r):
                XCTAssertTrue(r.valid)
            case .failure(let e):
                XCTFail("Unexpected error: \(e)")
            }
            expectation.fulfill()
        }
        await fulfillment(of: [expectation], timeout: 5)
    }

    func testValidateEmailCompletion_Failure_CallsCompletionWithError() async throws {
        MockURLProtocol.requestHandler = { _ in
            mockResponse(statusCode: 401, body: #"{"message":"Unauthorized"}"#)
        }
        let client = try makeClient()

        let expectation = XCTestExpectation(description: "completion called with error")
        client.validateEmail("user@example.com") { result in
            if case .failure(let e) = result {
                XCTAssertTrue(e is AuthenticationException)
            } else {
                XCTFail("Expected failure")
            }
            expectation.fulfill()
        }
        await fulfillment(of: [expectation], timeout: 5)
    }

    func testValidateBulkCompletion_Success_CallsCompletionWithResult() async throws {
        let bulkJSON = """
        {"results":[{"email":"a@example.com","domain":"example.com","valid":true,"disposable":false,
        "scam_domain":false,"mx_exists":true,"blacklisted_mx":false,"free_email":false,
        "risk_score":"low","risk_factors":[],"deliverability_score":80,
        "spf":"pass","dmarc":"pass","normalized_email":"a@example.com","is_aliased":false}]}
        """
        MockURLProtocol.requestHandler = { _ in mockResponse(statusCode: 200, body: bulkJSON) }
        let client = try makeClient()

        let expectation = XCTestExpectation(description: "bulk completion called")
        client.validateBulk(["a@example.com"]) { result in
            if case .success(let r) = result {
                XCTAssertEqual(r.total, 1)
            } else {
                XCTFail("Expected success")
            }
            expectation.fulfill()
        }
        await fulfillment(of: [expectation], timeout: 5)
    }

    // MARK: - Helper Methods

    func testIsValid_ValidEmail_ReturnsTrue() async throws {
        MockURLProtocol.requestHandler = { _ in mockResponse(statusCode: 200, body: validResultJSON) }
        let client = try makeClient()
        let valid = try await client.isValid("user@example.com")
        XCTAssertTrue(valid)
    }

    func testIsDisposable_DisposableEmail_ReturnsTrue() async throws {
        MockURLProtocol.requestHandler = { _ in mockResponse(statusCode: 200, body: disposableResultJSON) }
        let client = try makeClient()
        let disposable = try await client.isDisposable("temp@mailinator.com")
        XCTAssertTrue(disposable)
    }

    func testGetRiskScore_ReturnsString() async throws {
        MockURLProtocol.requestHandler = { _ in mockResponse(statusCode: 200, body: validResultJSON) }
        let client = try makeClient()
        let score = try await client.getRiskScore("user@example.com")
        XCTAssertEqual(score, "low")
    }

    func testGetDeliverabilityScore_ReturnsInt() async throws {
        MockURLProtocol.requestHandler = { _ in mockResponse(statusCode: 200, body: validResultJSON) }
        let client = try makeClient()
        let score = try await client.getDeliverabilityScore("user@example.com")
        XCTAssertEqual(score, 90)
    }

    // MARK: - X-API-Key Header

    func testValidateEmail_SetsXAPIKeyHeader() async throws {
        var capturedRequest: URLRequest?
        MockURLProtocol.requestHandler = { request in
            capturedRequest = request
            return mockResponse(statusCode: 200, body: validResultJSON)
        }
        let client = try makeClient()
        _ = try await client.validateEmail("user@example.com")

        XCTAssertEqual(capturedRequest?.value(forHTTPHeaderField: "X-API-Key"), "test-key")
        XCTAssertNil(capturedRequest?.value(forHTTPHeaderField: "Authorization"))
    }
}
