# Mailchk Swift SDK

Official Swift SDK for the [Mailchk](https://mailchk.io) email validation API, designed for iOS, macOS, tvOS, and watchOS applications.

[![Swift Package Manager](https://img.shields.io/badge/Swift_Package_Manager-compatible-orange?style=flat-square)](https://swift.org/package-manager/)
[![Platforms](https://img.shields.io/badge/Platforms-iOS%2015%20|%20macOS%2012%20|%20tvOS%2015%20|%20watchOS%208-yellowgreen?style=flat-square)](https://developer.apple.com/ios/)
[![Swift](https://img.shields.io/badge/Swift-5.7+-orange?style=flat-square)](https://swift.org/)
[![License](https://img.shields.io/badge/License-MIT-blue?style=flat-square)](LICENSE)

## Features

- **🚀 Modern Swift**: Built with async/await, Combine, and SwiftUI support
- **📱 Native iOS Integration**: Perfect for user registration and signup flows
- **⚡ Real-time Validation**: Live email validation with debouncing
- **🎨 SwiftUI Components**: Ready-to-use validation UI components
- **🔒 Comprehensive Validation**: Disposable detection, risk scoring, deliverability analysis
- **📊 Usage Monitoring**: Built-in API quota tracking
- **🎯 Business Rules**: Customizable validation rules for enterprise apps
- **🔄 Bulk Validation**: Validate up to 100 emails at once
- **⚠️ Smart Error Handling**: Detailed error types with retry logic
- **📋 Zero Dependencies**: Pure Swift implementation

## Installation

### Swift Package Manager

Add the following to your `Package.swift` file:

```swift
dependencies: [
    .package(url: "https://github.com/mailchk/mailchk-swift.git", from: "1.0.0")
]
```

Or add it through Xcode:
1. File → Add Package Dependencies
2. Enter: `https://github.com/mailchk/mailchk-swift.git`
3. Select your target and click "Add Package"

## Quick Start

```swift
import Mailchk

// Create client
let client = try MailchkClient(apiKey: "your-api-key")

// Validate an email
let result = try await client.validateEmail("user@example.com")

if result.isSafe {
    print("✅ Email is safe to use!")
} else {
    print("❌ Email rejected: \(result.statusDescription)")
}
```

## SwiftUI Integration

### Basic Email Field with Validation

```swift
import SwiftUI
import Mailchk

struct SignupForm: View {
    @StateObject private var emailValidator = EmailValidator(
        client: try! MailchkClient(apiKey: "your-api-key")
    )
    @State private var email = ""
    
    var body: some View {
        VStack {
            TextField("Email Address", text: $email)
                .textFieldStyle(.roundedBorder)
                .emailValidation($email, validator: emailValidator)
                .validationError(from: emailValidator)
            
            Button("Sign Up") {
                // Handle signup
            }
            .disabled(emailValidator.validationState != .valid)
        }
        .padding()
    }
}
```

### Advanced Signup Form with Business Rules

```swift
struct BusinessSignupForm: View {
    @StateObject private var emailValidator = EmailValidator(
        client: try! MailchkClient(apiKey: "your-api-key")
    )
    @State private var email = ""
    @State private var canProceed = false
    
    var body: some View {
        VStack(spacing: 16) {
            TextField("Work Email", text: $email)
                .textFieldStyle(.roundedBorder)
                .emailValidation($email, validator: emailValidator)
                .onChange(of: emailValidator.lastResult) { result in
                    updateValidationStatus(result)
                }
            
            if let result = emailValidator.lastResult {
                EmailAnalysisView(result: result)
            }
            
            Button("Continue") {
                // Handle business signup
            }
            .disabled(!canProceed)
        }
    }
    
    private func updateValidationStatus(_ result: ValidationResult?) {
        guard let result = result else {
            canProceed = false
            return
        }
        
        // Business validation rules
        canProceed = result.valid && 
                    !result.disposable && 
                    !result.freeEmail && 
                    result.deliverabilityScore >= 70 && 
                    !result.isHighRisk
    }
}
```

## Configuration

### Basic Configuration

```swift
// Simple configuration
let client = try MailchkClient(apiKey: "your-api-key")

// Custom configuration
let config = MailchkConfiguration(
    apiKey: "your-api-key",
    baseURL: "https://api.mailchk.io/v1",
    timeout: 30.0
)
let client = try MailchkClient(configuration: config)
```

### Environment Variables

```swift
// Set environment variables (useful for development):
// MAILCHK_API_KEY=your-api-key
// MAILCHK_BASE_URL=https://api.mailchk.io/v1  (optional)
// MAILCHK_TIMEOUT=30  (optional, seconds)

let client = try MailchkClient.fromEnvironment()
```

### Builder Pattern

```swift
let client = try MailchkClient.build { builder in
    builder
        .setAPIKey("your-api-key")
        .setBaseURL("https://custom-api.com")
        .setTimeout(45.0)
}
```

## Core Functionality

### Single Email Validation

```swift
let result = try await client.validateEmail("user@example.com")

print("Valid: \(result.valid)")
print("Safe: \(result.isSafe)")
print("Disposable: \(result.disposable)")
print("Risk: \(result.riskScore.description)")
print("Deliverability: \(result.deliverabilityScore)%")
print("Provider: \(result.emailProvider ?? "Unknown")")
```

### Bulk Email Validation

```swift
let emails = [
    "user1@gmail.com",
    "user2@tempmail.com", 
    "invalid@nonexistentdomain.com"
]

let result = try await client.validateEmails(emails)

print("Total: \(result.total)")
print("Valid: \(result.valid) (\(result.validPercentage)%)")
print("Safe emails: \(result.safeEmails.count)")
print("High-risk emails: \(result.highRiskEmails.count)")
```

### Quick Boolean Checks

```swift
// Simple boolean methods for quick checks
let isValid = try await client.isValid("user@gmail.com")
let isDisposable = try await client.isDisposable("temp@10minutemail.com")
let isSafe = try await client.isSafe("user@example.com")
let isDeliverable = try await client.isDeliverable("user@example.com", threshold: 80)

// Get specific values
let riskScore = try await client.getRiskScore("user@example.com")
let deliverabilityScore = try await client.getDeliverabilityScore("user@example.com")
```

### Usage Monitoring

```swift
let usage = try await client.getUsage()

print("Plan: \(usage.plan)")
print("Used: \(usage.used)/\(usage.limit)")
print("Usage: \(usage.percentageUsed)%")
print("Status: \(usage.usageStatus.description)")

if usage.isQuotaNearlyExhausted() {
    print("⚠️ Warning: Approaching quota limit!")
}
```

## Error Handling

The SDK provides comprehensive error handling with specific error types:

```swift
do {
    let result = try await client.validateEmail("user@example.com")
    // Handle success
} catch MailchkError.authenticationFailed(let message) {
    // Invalid API key
    print("Authentication failed: \(message)")
} catch MailchkError.rateLimitExceeded(let retryAfter, let message) {
    // Rate limited
    if let retryAfter = retryAfter {
        print("Rate limited. Retry after \(retryAfter) seconds")
    }
} catch MailchkError.validationFailed(let message) {
    // Invalid email format or parameters
    print("Validation error: \(message)")
} catch MailchkError.networkError(let underlying) {
    // Network connectivity issues
    print("Network error: \(underlying.localizedDescription)")
} catch {
    // Handle other errors
    print("Unexpected error: \(error.localizedDescription)")
}
```

### Error Properties

```swift
if let error = error as? MailchkError {
    print("Is retryable: \(error.isRetryable)")
    print("Should report: \(error.shouldReport)")
    if let retryDelay = error.retryDelay {
        print("Suggested retry delay: \(retryDelay) seconds")
    }
}
```

## SwiftUI Components

### EmailValidator ObservableObject

```swift
@StateObject private var emailValidator = EmailValidator(client: mailchkClient)

// Configure validation behavior
emailValidator.debounceDelay = 0.8  // Wait 800ms before validating
emailValidator.autoValidate = true  // Validate as user types

// Manual validation
emailValidator.validateEmail("user@example.com")

// Validation with debouncing (perfect for TextField onChange)
emailValidator.validateWithDebounce("user@example.com")
```

### Validation States

The `EmailValidationState` enum provides UI-friendly validation states:

```swift
switch emailValidator.validationState {
case .none:
    // No validation performed
case .validating:
    // Show loading indicator
case .valid:
    // Show success (green checkmark)
case .risky:
    // Show warning (orange exclamation)
case .invalid:
    // Show error (red X)
case .error:
    // Show error state
}
```

### Custom Validation Views

```swift
struct EmailAnalysisView: View {
    let result: ValidationResult
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: result.isSafe ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                    .foregroundColor(result.isSafe ? .green : .orange)
                
                Text("Email Analysis")
                    .font(.headline)
                
                Spacer()
                
                Text("\(result.deliverabilityScore)%")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(deliverabilityColor(result.deliverabilityScore))
            }
            
            if result.disposable {
                Label("Temporary email provider", systemImage: "clock.circle.fill")
                    .foregroundColor(.orange)
                    .font(.caption)
            }
            
            if !result.riskFactors.isEmpty {
                Label("Risk factors: \(result.riskFactors.joined(separator: ", "))", 
                      systemImage: "exclamationmark.triangle.fill")
                    .foregroundColor(.orange)
                    .font(.caption)
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
    }
}
```

## Advanced Usage

### Custom Business Rules

```swift
extension ValidationResult {
    /// Check if email meets enterprise requirements
    var meetsEnterpriseStandards: Bool {
        return valid &&
               !disposable &&
               !freeEmail &&
               deliverabilityScore >= 80 &&
               riskScore == .low &&
               hasValidAuth
    }
    
    /// Get user-friendly rejection reason
    var enterpriseRejectionReason: String? {
        if !valid { return "Invalid email format" }
        if disposable { return "Disposable emails not allowed" }
        if freeEmail { return "Please use your work email" }
        if deliverabilityScore < 80 { return "Email may not be deliverable" }
        if isHighRisk { return "Email failed security checks" }
        return nil
    }
}
```

### Retry Logic for Rate Limiting

```swift
func validateEmailWithRetry(_ email: String, maxRetries: Int = 3) async throws -> ValidationResult {
    var retries = 0
    
    while retries < maxRetries {
        do {
            return try await client.validateEmail(email)
        } catch MailchkError.rateLimitExceeded(let retryAfter, _) {
            retries += 1
            guard retries < maxRetries else { throw error }
            
            let delay = retryAfter ?? 60.0
            try await Task.sleep(nanoseconds: UInt64(delay * 1_000_000_000))
        }
    }
    
    throw MailchkError.unknown(message: "Max retries exceeded")
}
```

### Background Validation

```swift
class BackgroundEmailValidator {
    private let client: MailchkClient
    
    func validateInBackground(_ emails: [String]) async {
        await withTaskGroup(of: Void.self) { group in
            for email in emails {
                group.addTask {
                    do {
                        let result = try await self.client.validateEmail(email)
                        await self.processResult(email: email, result: result)
                    } catch {
                        await self.processError(email: email, error: error)
                    }
                }
            }
        }
    }
}
```

## Validation Result Properties

| Property | Type | Description |
|----------|------|-------------|
| `email` | String | The validated email address |
| `domain` | String | The email domain |
| `valid` | Bool | Whether the email is valid |
| `disposable` | Bool | Whether it's a disposable/temporary email |
| `scamDomain` | Bool | Whether the domain is a known scam domain |
| `mxExists` | Bool | Whether the domain has MX records |
| `mxRecords` | [MxRecord] | MX records with exchange and priority |
| `blacklistedMx` | Bool | Whether MX host is on a blacklist |
| `freeEmail` | Bool | Whether it's a free email provider |
| `didYouMean` | String? | Suggested correction for misspelled domains |
| `riskScore` | RiskScore | Risk level: `.low`, `.medium`, `.high`, or `.critical` |
| `riskFactors` | [String] | Specific reasons contributing to the risk score |
| `reason` | String? | Reason if the email is invalid |
| `emailProvider` | String? | Identified email provider name |
| `deliverabilityScore` | Int | Deliverability score from 0-100 |
| `spf` | String | SPF record status: "pass", "fail", or "none" |
| `dmarc` | String | DMARC record status: "pass", "fail", or "none" |
| `normalizedEmail` | String | Canonical/normalized form of the email |
| `isAliased` | Bool | Whether the email uses an alias |
| `aliasType` | String? | Type of alias used |

### Helper Properties & Methods

```swift
result.isSafe                           // Valid and not high risk
result.isHighRisk                       // High or critical risk level
result.isDeliverable(threshold: 80)     // Meets deliverability threshold
result.hasValidAuth                     // SPF and DMARC both pass
result.statusDescription                // User-friendly status
```

## Examples

The SDK includes comprehensive SwiftUI examples:

- **[SignupFormExample.swift](Examples/SignupFormExample.swift)** - Complete signup form with validation
- **[UsageMonitoringExample.swift](Examples/UsageMonitoringExample.swift)** - API usage dashboard
- **[BulkValidationExample.swift](Examples/BulkValidationExample.swift)** - Bulk email validation interface

### Running Examples

1. Clone the repository
2. Open `Package.swift` in Xcode
3. Update API keys in the example files
4. Run the examples directly in Xcode

## Requirements

- **iOS 15.0+** / **macOS 12.0+** / **tvOS 15.0+** / **watchOS 8.0+**
- **Xcode 14.0+**
- **Swift 5.7+**
- **Valid Mailchk API key** ([Get one free](https://mailchk.io))

## Dependencies

- **Zero external dependencies** - Pure Swift implementation
- Uses only Foundation and SwiftUI (for UI components)

## Performance

- **Async/Await**: Modern concurrency for responsive UIs
- **Debounced Validation**: Automatic debouncing for real-time validation
- **Memory Efficient**: Lightweight models with value types
- **Network Optimized**: Efficient HTTP client with proper timeout handling
- **UI Responsive**: All validation runs off the main thread

## Best Practices

### For User Registration

```swift
// 1. Use real-time validation with debouncing
TextField("Email", text: $email)
    .emailValidation($email, validator: emailValidator)

// 2. Implement business rules
extension ValidationResult {
    var allowedForSignup: Bool {
        return valid && !disposable && deliverabilityScore >= 60
    }
}

// 3. Provide helpful feedback
if let suggestion = result.didYouMean {
    Text("Did you mean: \(suggestion)?")
        .foregroundColor(.blue)
        .onTapGesture {
            email = suggestion
        }
}
```

### For Enterprise Apps

```swift
// Reject free email providers for business accounts
if result.freeEmail {
    Text("Please use your work email address")
        .foregroundColor(.orange)
}

// Check domain authentication
if !result.hasValidAuth {
    Text("Domain lacks proper email authentication")
        .foregroundColor(.yellow)
}
```

## Testing

Run the test suite:

```bash
swift test
```

The SDK includes comprehensive unit tests covering:
- All validation logic
- Error handling scenarios
- Configuration management
- SwiftUI integration

## Contributing

1. Fork the repository
2. Create your feature branch (`git checkout -b feature/amazing-feature`)
3. Commit your changes (`git commit -m 'Add amazing feature'`)
4. Push to the branch (`git push origin feature/amazing-feature`)
5. Open a Pull Request

## License

This project is licensed under the MIT License - see the [LICENSE](LICENSE) file for details.

## Support

- **Documentation**: https://mailchk.io/docs/swift
- **Email**: support@mailchk.io
- **Issues**: https://github.com/mailchk/mailchk-swift/issues
- **Swift Package**: https://github.com/mailchk/mailchk-swift

## Changelog

### v1.0.0

- Initial release
- Full email validation API support
- SwiftUI integration with real-time validation
- Async/await support with modern Swift concurrency
- Comprehensive error handling
- Bulk validation support
- Usage monitoring and quota tracking
- Zero external dependencies
- Complete documentation and examples
- iOS 15+ / macOS 12+ / tvOS 15+ / watchOS 8+ support