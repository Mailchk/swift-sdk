import Foundation

// MARK: - Module Export

/// Mailchk Swift SDK for email validation
///
/// The Mailchk SDK provides comprehensive email validation for iOS applications,
/// including disposable email detection, risk scoring, and deliverability analysis.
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
/// ## SwiftUI Integration
///
/// ```swift
/// @StateObject private var validator = EmailValidator(client: mailchkClient)
///
/// TextField("Email", text: $email)
///     .emailValidation($email, validator: validator)
/// ```
///
/// For more information, visit: https://mailchk.io/docs/swift

// Re-export all public types for convenient importing
@_exported import struct Mailchk.MailchkClient
@_exported import struct Mailchk.MailchkConfiguration
@_exported import class Mailchk.MailchkConfigurationBuilder
@_exported import struct Mailchk.ValidationResult
@_exported import struct Mailchk.BulkValidationResult
@_exported import struct Mailchk.UsageInfo
@_exported import struct Mailchk.MxRecord
@_exported import enum Mailchk.RiskScore
@_exported import enum Mailchk.UsageStatus
@_exported import enum Mailchk.MailchkError

// MARK: - Version

/// Current version of the Mailchk Swift SDK
public let MailchkVersion = "1.0.0"