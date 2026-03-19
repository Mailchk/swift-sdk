import Foundation

// MARK: - MailchkConfiguration

/// Configuration for the Mailchk client
public struct MailchkConfiguration {
    
    // MARK: - Properties
    
    /// API key for authentication
    public let apiKey: String
    
    /// Base URL for the Mailchk API
    public let baseURL: String
    
    /// Request timeout in seconds
    public let timeout: TimeInterval
    
    // MARK: - Initialization
    
    /// Create a new configuration
    /// - Parameters:
    ///   - apiKey: Your Mailchk API key
    ///   - baseURL: Base URL for the API (default: https://api.mailchk.io/v1)
    ///   - timeout: Request timeout in seconds (default: 30)
    public init(
        apiKey: String,
        baseURL: String = "https://api.mailchk.io/v1",
        timeout: TimeInterval = 30.0
    ) {
        self.apiKey = apiKey
        self.baseURL = baseURL
        self.timeout = timeout
    }
    
    /// Load configuration from environment variables
    /// - Returns: Configuration loaded from environment
    /// - Throws: Configuration error if required values are missing
    public static func fromEnvironment() throws -> MailchkConfiguration {
        guard let apiKey = ProcessInfo.processInfo.environment["MAILCHK_API_KEY"],
              !apiKey.isEmpty else {
            throw MailchkError.configurationError(
                message: "MAILCHK_API_KEY environment variable is required"
            )
        }
        
        let baseURL = ProcessInfo.processInfo.environment["MAILCHK_BASE_URL"] ?? "https://api.mailchk.io/v1"
        
        let timeout: TimeInterval
        if let timeoutString = ProcessInfo.processInfo.environment["MAILCHK_TIMEOUT"],
           let timeoutValue = TimeInterval(timeoutString), timeoutValue > 0 {
            timeout = timeoutValue
        } else {
            timeout = 30.0
        }
        
        return MailchkConfiguration(
            apiKey: apiKey,
            baseURL: baseURL,
            timeout: timeout
        )
    }
}

// MARK: - MailchkConfiguration Extensions

public extension MailchkConfiguration {
    /// Create a copy of the configuration with modified values
    /// - Parameters:
    ///   - apiKey: New API key (optional)
    ///   - baseURL: New base URL (optional)
    ///   - timeout: New timeout (optional)
    /// - Returns: New configuration instance
    func with(
        apiKey: String? = nil,
        baseURL: String? = nil,
        timeout: TimeInterval? = nil
    ) -> MailchkConfiguration {
        return MailchkConfiguration(
            apiKey: apiKey ?? self.apiKey,
            baseURL: baseURL ?? self.baseURL,
            timeout: timeout ?? self.timeout
        )
    }
}

// MARK: - MailchkConfiguration + Builder

/// Builder pattern for creating MailchkConfiguration
public final class MailchkConfigurationBuilder {
    
    // MARK: - Properties
    
    private var apiKey: String = ""
    private var baseURL: String = "https://api.mailchk.io/v1"
    private var timeout: TimeInterval = 30.0
    
    // MARK: - Builder Methods
    
    /// Set the API key
    /// - Parameter apiKey: Your Mailchk API key
    /// - Returns: Builder instance for chaining
    @discardableResult
    public func setAPIKey(_ apiKey: String) -> MailchkConfigurationBuilder {
        self.apiKey = apiKey
        return self
    }
    
    /// Set the base URL
    /// - Parameter baseURL: Base URL for the API
    /// - Returns: Builder instance for chaining
    @discardableResult
    public func setBaseURL(_ baseURL: String) -> MailchkConfigurationBuilder {
        self.baseURL = baseURL
        return self
    }
    
    /// Set the timeout
    /// - Parameter timeout: Request timeout in seconds
    /// - Returns: Builder instance for chaining
    @discardableResult
    public func setTimeout(_ timeout: TimeInterval) -> MailchkConfigurationBuilder {
        self.timeout = timeout
        return self
    }
    
    /// Build the configuration
    /// - Returns: Configured MailchkConfiguration instance
    /// - Throws: Configuration error if required values are invalid
    public func build() throws -> MailchkConfiguration {
        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw MailchkError.configurationError(message: "API key is required")
        }
        
        guard timeout > 0 else {
            throw MailchkError.configurationError(message: "Timeout must be greater than 0")
        }
        
        return MailchkConfiguration(
            apiKey: apiKey.trimmingCharacters(in: .whitespacesAndNewlines),
            baseURL: baseURL,
            timeout: timeout
        )
    }
}

// MARK: - Convenience Extensions

public extension MailchkClient {
    /// Create a client from environment variables
    /// - Returns: Configured MailchkClient
    /// - Throws: Configuration error if environment variables are invalid
    static func fromEnvironment() throws -> MailchkClient {
        let configuration = try MailchkConfiguration.fromEnvironment()
        return try MailchkClient(configuration: configuration)
    }
    
    /// Create a client using the builder pattern
    /// - Parameter builderBlock: Configuration builder block
    /// - Returns: Configured MailchkClient
    /// - Throws: Configuration error if builder configuration is invalid
    static func build(_ builderBlock: (MailchkConfigurationBuilder) -> Void) throws -> MailchkClient {
        let builder = MailchkConfigurationBuilder()
        builderBlock(builder)
        let configuration = try builder.build()
        return try MailchkClient(configuration: configuration)
    }
}