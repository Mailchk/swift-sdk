import Foundation

// MARK: - Email Regex

/// Matches valid email addresses per the API specification.
private let emailRegex = try! NSRegularExpression(pattern: #"^[^\s@]+@[^\s@]+\.[^\s@]+$"#)

// MARK: - MailchkClient

/// Main client for the Mailchk email validation API.
public final class MailchkClient {

    // MARK: - Properties

    private let httpClient: HTTPClient

    /// Active configuration for this client.
    public let configuration: MailchkConfiguration

    // MARK: - Initialization

    /// Create a client with the given configuration.
    public init(configuration: MailchkConfiguration) throws {
        let trimmedKey = configuration.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            throw ConfigurationException(message: "API key cannot be empty")
        }
        guard let baseURL = URL(string: configuration.baseURL) else {
            throw ConfigurationException(message: "Invalid base URL: \(configuration.baseURL)")
        }

        self.configuration = configuration

        let sessionConfig = URLSessionConfiguration.default
        sessionConfig.timeoutIntervalForRequest = configuration.timeout
        sessionConfig.timeoutIntervalForResource = configuration.timeout
        let session = URLSession(configuration: sessionConfig)

        self.httpClient = HTTPClient(baseURL: baseURL, apiKey: trimmedKey, session: session)
    }

    /// Create a client with just an API key (uses default base URL and timeout).
    public convenience init(apiKey: String) throws {
        try self.init(configuration: MailchkConfiguration(apiKey: apiKey))
    }

    /// Internal initializer that accepts a custom URLSession (used for testing).
    internal init(configuration: MailchkConfiguration, session: URLSession) throws {
        let trimmedKey = configuration.apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedKey.isEmpty else {
            throw ConfigurationException(message: "API key cannot be empty")
        }
        guard let baseURL = URL(string: configuration.baseURL) else {
            throw ConfigurationException(message: "Invalid base URL: \(configuration.baseURL)")
        }

        self.configuration = configuration
        self.httpClient = HTTPClient(baseURL: baseURL, apiKey: trimmedKey, session: session)
    }
}

// MARK: - Async Validation

public extension MailchkClient {

    /// Validate a single email address — async/await variant.
    ///
    /// The email is trimmed and lowercased before being sent.
    func validateEmail(_ email: String) async throws -> ValidationResult {
        let normalized = try normalizeAndValidate(email)
        return try await httpClient.get(
            path: "/check",
            queryItems: [URLQueryItem(name: "email", value: normalized)],
            responseType: ValidationResult.self
        )
    }

    /// Validate up to 100 email addresses — async/await variant.
    ///
    /// Each email is trimmed and lowercased before being sent.
    /// Aggregate counts are computed client-side from the results list.
    func validateBulk(_ emails: [String]) async throws -> BulkValidationResult {
        guard !emails.isEmpty else {
            throw ValidationException(message: "Email list cannot be empty", code: nil)
        }
        guard emails.count <= 100 else {
            throw ValidationException(message: "Too many emails: maximum is 100", code: nil)
        }

        let normalized: [String] = try emails.enumerated().map { index, email in
            do {
                return try normalizeAndValidate(email)
            } catch {
                throw ValidationException(message: "Invalid email at index \(index): \(email)", code: nil)
            }
        }

        let apiResp = try await httpClient.post(
            path: "/check/bulk",
            body: ["emails": normalized],
            responseType: BulkAPIResponse.self
        )

        return BulkValidationResult(from: apiResp.results)
    }
}

// MARK: - Sync (Completion Handler) Variants

public extension MailchkClient {

    /// Validate a single email address — completion handler variant.
    func validateEmail(_ email: String, completion: @escaping (Result<ValidationResult, Error>) -> Void) {
        Task {
            do {
                let result = try await validateEmail(email)
                completion(.success(result))
            } catch {
                completion(.failure(error))
            }
        }
    }

    /// Validate up to 100 email addresses — completion handler variant.
    func validateBulk(_ emails: [String], completion: @escaping (Result<BulkValidationResult, Error>) -> Void) {
        Task {
            do {
                let result = try await validateBulk(emails)
                completion(.success(result))
            } catch {
                completion(.failure(error))
            }
        }
    }
}

// MARK: - Helper Methods

public extension MailchkClient {

    /// Returns true if the email is valid.
    func isValid(_ email: String) async throws -> Bool {
        try await validateEmail(email).valid
    }

    /// Returns true if the email is from a disposable provider.
    func isDisposable(_ email: String) async throws -> Bool {
        try await validateEmail(email).disposable
    }

    /// Returns the risk score string for the email ("low", "medium", "high", or "critical").
    func getRiskScore(_ email: String) async throws -> String {
        try await validateEmail(email).riskScore.rawValue
    }

    /// Returns the deliverability score (0–100) for the email.
    func getDeliverabilityScore(_ email: String) async throws -> Int {
        try await validateEmail(email).deliverabilityScore
    }
}

// MARK: - Input Validation

private func normalizeAndValidate(_ email: String) throws -> String {
    let trimmed = email.trimmingCharacters(in: .whitespacesAndNewlines)
    guard !trimmed.isEmpty else {
        throw ValidationException(message: "Email cannot be empty", code: nil)
    }
    let range = NSRange(trimmed.startIndex..., in: trimmed)
    guard emailRegex.firstMatch(in: trimmed, range: range) != nil else {
        throw ValidationException(message: "Invalid email format: \(trimmed)", code: nil)
    }
    return trimmed.lowercased()
}

// MARK: - Internal API Response Type

/// Wraps the raw API response for bulk validation (only `results` is returned by the API).
internal struct BulkAPIResponse: Decodable {
    let results: [ValidationResult]
}

// MARK: - Factory Extensions

public extension MailchkClient {

    /// Create a client from environment variables.
    ///
    /// Reads `MAILCHK_API_KEY`, `MAILCHK_BASE_URL` (optional), and `MAILCHK_TIMEOUT` (optional).
    static func fromEnvironment() throws -> MailchkClient {
        let configuration = try MailchkConfiguration.fromEnvironment()
        return try MailchkClient(configuration: configuration)
    }

    /// Create a client using the builder pattern.
    static func build(_ builderBlock: (MailchkConfigurationBuilder) -> Void) throws -> MailchkClient {
        let builder = MailchkConfigurationBuilder()
        builderBlock(builder)
        let configuration = try builder.build()
        return try MailchkClient(configuration: configuration)
    }
}
