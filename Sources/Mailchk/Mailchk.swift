/// Mailchk Swift SDK for email validation.
///
/// ## Quick Start
///
/// ```swift
/// import Mailchk
///
/// let client = try MailchkClient(apiKey: "your-api-key")
/// let result = try await client.validateEmail("user@example.com")
///
/// if result.isSafe {
///     print("Email is safe to use!")
/// }
/// ```
///
/// ## Bulk Validation
///
/// ```swift
/// let bulk = try await client.validateBulk(["a@example.com", "b@example.com"])
/// print("Valid: \(bulk.valid)/\(bulk.total)")
/// ```
///
/// For more information, visit: https://mailchk.io/docs/swift

// MARK: - Version

/// Current version of the Mailchk Swift SDK.
public let MailchkVersion = "1.0.0"
