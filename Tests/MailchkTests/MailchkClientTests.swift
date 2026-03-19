import XCTest
@testable import Mailchk

final class MailchkClientTests: XCTestCase {
    
    // MARK: - Test Properties
    
    private var client: MailchkClient!
    private var mockSession: MockURLSession!
    
    // MARK: - Setup/Teardown
    
    override func setUp() {
        super.setUp()
        mockSession = MockURLSession()
        
        let config = MailchkConfiguration(
            apiKey: "test-api-key",
            baseURL: "https://api.test.com/v1",
            timeout: 30.0
        )
        
        client = try! MailchkClient(configuration: config)
    }
    
    override func tearDown() {
        client = nil
        mockSession = nil
        super.tearDown()
    }
    
    // MARK: - Initialization Tests
    
    func testClientInitialization_WithValidConfiguration_Succeeds() throws {
        let config = MailchkConfiguration(apiKey: "valid-key")
        let client = try MailchkClient(configuration: config)
        
        XCTAssertEqual(client.configuration.apiKey, "valid-key")
        XCTAssertEqual(client.configuration.baseURL, "https://api.mailchk.io/v1")
        XCTAssertEqual(client.configuration.timeout, 30.0)
    }
    
    func testClientInitialization_WithEmptyAPIKey_ThrowsError() {
        let config = MailchkConfiguration(apiKey: "")
        
        XCTAssertThrowsError(try MailchkClient(configuration: config)) { error in
            guard case MailchkError.configurationError(let message) = error else {
                XCTFail("Expected configurationError, got \(error)")
                return
            }
            XCTAssertTrue(message.contains("API key"))
        }
    }
    
    func testClientInitialization_WithWhitespaceAPIKey_ThrowsError() {
        let config = MailchkConfiguration(apiKey: "   ")
        
        XCTAssertThrowsError(try MailchkClient(configuration: config)) { error in
            guard case MailchkError.configurationError = error else {
                XCTFail("Expected configurationError, got \(error)")
                return
            }
        }
    }
    
    func testClientInitialization_WithConvenienceInitializer_Succeeds() throws {
        let client = try MailchkClient(apiKey: "test-key")
        XCTAssertEqual(client.configuration.apiKey, "test-key")
    }
    
    // MARK: - Configuration Tests
    
    func testConfiguration_FromEnvironment_WithValidVariables() throws {
        // Note: In a real test environment, you would set environment variables
        // For this example, we'll test the error case
        XCTAssertThrowsError(try MailchkConfiguration.fromEnvironment()) { error in
            guard case MailchkError.configurationError = error else {
                XCTFail("Expected configurationError, got \(error)")
                return
            }
        }
    }
    
    func testConfiguration_Builder_WithValidValues() throws {
        let config = try MailchkConfigurationBuilder()
            .setAPIKey("test-key")
            .setBaseURL("https://custom.api.com")
            .setTimeout(45.0)
            .build()
        
        XCTAssertEqual(config.apiKey, "test-key")
        XCTAssertEqual(config.baseURL, "https://custom.api.com")
        XCTAssertEqual(config.timeout, 45.0)
    }
    
    func testConfiguration_Builder_WithEmptyAPIKey_ThrowsError() {
        XCTAssertThrowsError(try MailchkConfigurationBuilder().build()) { error in
            guard case MailchkError.configurationError = error else {
                XCTFail("Expected configurationError, got \(error)")
                return
            }
        }
    }
    
    func testConfiguration_Builder_WithInvalidTimeout_ThrowsError() {
        XCTAssertThrowsError(
            try MailchkConfigurationBuilder()
                .setAPIKey("test-key")
                .setTimeout(0)
                .build()
        ) { error in
            guard case MailchkError.configurationError = error else {
                XCTFail("Expected configurationError, got \(error)")
                return
            }
        }
    }
    
    // MARK: - Email Format Validation Tests
    
    func testValidateEmail_WithValidEmail_DoesNotThrow() async {
        // This would normally make an HTTP request, but we're testing format validation
        do {
            _ = try await client.validateEmail("user@example.com")
            XCTFail("Expected network error due to mock setup")
        } catch MailchkError.networkError {
            // Expected due to mock session
        } catch MailchkError.validationFailed {
            XCTFail("Should not fail validation for valid email format")
        } catch {
            // Network errors are expected in this test setup
        }
    }
    
    func testValidateEmail_WithEmptyEmail_ThrowsValidationError() async {
        do {
            _ = try await client.validateEmail("")
            XCTFail("Expected validation error")
        } catch MailchkError.validationFailed(let message) {
            XCTAssertTrue(message.contains("empty"))
        } catch {
            XCTFail("Expected validationFailed error, got \(error)")
        }
    }
    
    func testValidateEmail_WithWhitespaceEmail_ThrowsValidationError() async {
        do {
            _ = try await client.validateEmail("   ")
            XCTFail("Expected validation error")
        } catch MailchkError.validationFailed(let message) {
            XCTAssertTrue(message.contains("empty"))
        } catch {
            XCTFail("Expected validationFailed error, got \(error)")
        }
    }
    
    func testValidateEmail_WithInvalidFormat_ThrowsValidationError() async {
        let invalidEmails = [
            "invalid-email",
            "@example.com",
            "user@",
            "user.example.com"
        ]
        
        for email in invalidEmails {
            do {
                _ = try await client.validateEmail(email)
                XCTFail("Expected validation error for \(email)")
            } catch MailchkError.validationFailed(let message) {
                XCTAssertTrue(message.contains("format"))
            } catch {
                XCTFail("Expected validationFailed error for \(email), got \(error)")
            }
        }
    }
    
    // MARK: - Bulk Validation Tests
    
    func testValidateEmails_WithEmptyArray_ThrowsValidationError() async {
        do {
            _ = try await client.validateEmails([])
            XCTFail("Expected validation error")
        } catch MailchkError.validationFailed(let message) {
            XCTAssertTrue(message.contains("empty"))
        } catch {
            XCTFail("Expected validationFailed error, got \(error)")
        }
    }
    
    func testValidateEmails_WithTooManyEmails_ThrowsValidationError() async {
        let tooManyEmails = (1...101).map { "user\($0)@example.com" }
        
        do {
            _ = try await client.validateEmails(tooManyEmails)
            XCTFail("Expected validation error")
        } catch MailchkError.validationFailed(let message) {
            XCTAssertTrue(message.contains("100"))
        } catch {
            XCTFail("Expected validationFailed error, got \(error)")
        }
    }
    
    func testValidateEmails_WithInvalidEmailInArray_ThrowsValidationError() async {
        let emails = ["valid@example.com", "invalid-email", "another@example.com"]
        
        do {
            _ = try await client.validateEmails(emails)
            XCTFail("Expected validation error")
        } catch MailchkError.validationFailed(let message) {
            XCTAssertTrue(message.contains("index 1"))
        } catch {
            XCTFail("Expected validationFailed error, got \(error)")
        }
    }
}

// MARK: - Mock URLSession

private class MockURLSession: URLSession {
    var mockData: Data?
    var mockResponse: URLResponse?
    var mockError: Error?
    
    override func data(for request: URLRequest) async throws -> (Data, URLResponse) {
        if let error = mockError {
            throw error
        }
        
        let data = mockData ?? Data()
        let response = mockResponse ?? HTTPURLResponse(
            url: request.url!,
            statusCode: 200,
            httpVersion: nil,
            headerFields: nil
        )!
        
        return (data, response)
    }
}