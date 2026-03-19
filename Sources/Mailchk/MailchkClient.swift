import Foundation

// MARK: - MailchkClient

/// Main client for the Mailchk email validation API
@MainActor
public final class MailchkClient: ObservableObject {
    
    // MARK: - Properties
    
    private let httpClient: HTTPClient
    
    /// Current configuration
    public let configuration: MailchkConfiguration
    
    // MARK: - Initialization
    
    /// Create a new Mailchk client
    /// - Parameter configuration: Client configuration
    public init(configuration: MailchkConfiguration) throws {
        guard !configuration.apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw MailchkError.configurationError(message: "API key cannot be empty")
        }
        
        guard let baseURL = URL(string: configuration.baseURL) else {
            throw MailchkError.configurationError(message: "Invalid base URL: \(configuration.baseURL)")
        }
        
        self.configuration = configuration
        
        let sessionConfig = URLSessionConfiguration.default
        sessionConfig.timeoutIntervalForRequest = configuration.timeout
        sessionConfig.timeoutIntervalForResource = configuration.timeout
        
        let session = URLSession(configuration: sessionConfig)
        self.httpClient = HTTPClient(baseURL: baseURL, apiKey: configuration.apiKey, session: session)
    }
    
    /// Create a new Mailchk client with just an API key
    /// - Parameter apiKey: Your Mailchk API key
    public convenience init(apiKey: String) throws {
        let config = MailchkConfiguration(apiKey: apiKey)
        try self.init(configuration: config)
    }
}

// MARK: - Email Validation

public extension MailchkClient {
    /// Validate a single email address
    /// - Parameter email: Email address to validate
    /// - Returns: Validation result
    func validateEmail(_ email: String) async throws -> ValidationResult {
        // Basic email format validation
        try validateEmailFormat(email)
        
        let request = EmailValidationRequest(email: email.trimmingCharacters(in: .whitespacesAndNewlines))
        return try await httpClient.post(
            path: "/check",
            body: request,
            responseType: ValidationResult.self
        )
    }
    
    /// Validate multiple email addresses (up to 100)
    /// - Parameter emails: Array of email addresses to validate
    /// - Returns: Bulk validation result
    func validateEmails(_ emails: [String]) async throws -> BulkValidationResult {
        guard !emails.isEmpty else {
            throw MailchkError.validationFailed(message: "Email list cannot be empty")
        }
        
        guard emails.count <= 100 else {
            throw MailchkError.validationFailed(message: "Too many emails (maximum 100)")
        }
        
        // Validate all email formats
        for (index, email) in emails.enumerated() {
            do {
                try validateEmailFormat(email)
            } catch {
                throw MailchkError.validationFailed(message: "Invalid email at index \(index): \(email)")
            }
        }
        
        let trimmedEmails = emails.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        let request = BulkEmailValidationRequest(emails: trimmedEmails)
        
        return try await httpClient.post(
            path: "/check/bulk",
            body: request,
            responseType: BulkValidationResult.self
        )
    }
}

// MARK: - Usage Information

public extension MailchkClient {
    /// Get API usage information
    /// - Returns: Current usage statistics
    func getUsage() async throws -> UsageInfo {
        return try await httpClient.get(
            path: "/usage",
            responseType: UsageInfo.self
        )
    }
}

// MARK: - Convenience Methods

public extension MailchkClient {
    /// Check if an email is valid
    /// - Parameter email: Email address to check
    /// - Returns: True if the email is valid
    func isValid(_ email: String) async throws -> Bool {
        let result = try await validateEmail(email)
        return result.valid
    }
    
    /// Check if an email is from a disposable provider
    /// - Parameter email: Email address to check
    /// - Returns: True if the email is disposable
    func isDisposable(_ email: String) async throws -> Bool {
        let result = try await validateEmail(email)
        return result.disposable
    }
    
    /// Check if an email is safe to use (valid and not high risk)
    /// - Parameter email: Email address to check
    /// - Returns: True if the email is safe
    func isSafe(_ email: String) async throws -> Bool {
        let result = try await validateEmail(email)
        return result.isSafe
    }
    
    /// Get the risk score for an email
    /// - Parameter email: Email address to check
    /// - Returns: Risk score level
    func getRiskScore(_ email: String) async throws -> RiskScore {
        let result = try await validateEmail(email)
        return result.riskScore
    }
    
    /// Get the deliverability score for an email
    /// - Parameter email: Email address to check
    /// - Returns: Deliverability score (0-100)
    func getDeliverabilityScore(_ email: String) async throws -> Int {
        let result = try await validateEmail(email)
        return result.deliverabilityScore
    }
    
    /// Check if an email is deliverable
    /// - Parameters:
    ///   - email: Email address to check
    ///   - threshold: Minimum deliverability score (default: 50)
    /// - Returns: True if the email meets the deliverability threshold
    func isDeliverable(_ email: String, threshold: Int = 50) async throws -> Bool {
        let result = try await validateEmail(email)
        return result.isDeliverable(threshold: threshold)
    }
}

// MARK: - Email Format Validation

private extension MailchkClient {
    /// Validate email format before sending to API
    func validateEmailFormat(_ email: String) throws {
        let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !trimmed.isEmpty else {
            throw MailchkError.validationFailed(message: "Email cannot be empty")
        }
        
        // Basic email format validation using NSDataDetector
        let detector = try NSDataDetector(types: NSTextCheckingResult.CheckingType.link.rawValue)
        let range = NSRange(location: 0, length: trimmed.utf16.count)
        let matches = detector.matches(in: trimmed, options: [], range: range)
        
        let isValidEmail = matches.count == 1 &&
                          matches.first?.url?.scheme == "mailto" &&
                          matches.first?.range.location == 0 &&
                          matches.first?.range.length == trimmed.utf16.count
        
        guard isValidEmail else {
            throw MailchkError.validationFailed(message: "Invalid email format")
        }
    }
}