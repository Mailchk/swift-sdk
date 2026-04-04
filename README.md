# Mailchk Swift SDK

Official Swift SDK for the [Mailchk](https://mailchk.io) email validation API, designed for iOS, macOS, tvOS, and watchOS applications.

[![Swift Package Manager](https://img.shields.io/badge/Swift_Package_Manager-compatible-orange?style=flat-square)](https://swift.org/package-manager/)
[![Platforms](https://img.shields.io/badge/Platforms-iOS%2015%20|%20macOS%2012%20|%20tvOS%2015%20|%20watchOS%208-yellowgreen?style=flat-square)](https://developer.apple.com/ios/)
[![Swift](https://img.shields.io/badge/Swift-5.7+-orange?style=flat-square)](https://swift.org/)
[![License](https://img.shields.io/badge/License-MIT-blue?style=flat-square)](LICENSE)

## Features

- **Modern Swift** — async/await with completion-handler fallbacks for UIKit/AppKit
- **Native iOS Integration** — perfect for signup and registration flows
- **SwiftUI Components** — `EmailValidator` ObservableObject with debounced validation
- **Comprehensive Validation** — disposable detection, risk scoring, deliverability analysis, alias detection
- **Bulk Validation** — validate up to 100 emails in one request
- **Typed Error Hierarchy** — `AuthenticationException`, `RateLimitException`, `ValidationException`, `ApiException`
- **Zero Dependencies** — Foundation only

## Dependencies

This SDK has **no external dependencies**. It uses only:

- `Foundation` — networking (`URLSession`), JSON decoding
- `SwiftUI` / `Combine` — SwiftUI integration (`EmailValidator`)  only; not required if you don't use it

The `SwiftUI` module is compiled conditionally only when building for Apple platforms that support it (iOS 15+, macOS 12+, tvOS 15+, watchOS 8+).

## Installation

### Swift Package Manager

Add the following to your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/mailchk/mailchk-swift.git", from: "1.0.0")
]
```

Or in Xcode: **File → Add Package Dependencies**, enter the repository URL, and select your target.

## Quick Start

```swift
import Mailchk

// Create client
let client = try MailchkClient(apiKey: "your-api-key")

// Validate a single email
let result = try await client.validateEmail("user@example.com")

if result.isSafe {
    print("Email is safe — deliverability: \(result.deliverabilityScore)%")
} else {
    print("Rejected: \(result.statusDescription)")
}

// Bulk validation (up to 100 emails)
let bulk = try await client.validateBulk(["a@example.com", "b@example.com"])
print("Valid: \(bulk.valid)/\(bulk.total)  (\(String(format: "%.0f", bulk.validPercentage))%)")
```

## Configuration

### Direct Initialization

```swift
// Minimal — uses default base URL (https://api.mailchk.io/v1) and 30 s timeout
let client = try MailchkClient(apiKey: "your-api-key")

// Full configuration
let config = MailchkConfiguration(
    apiKey: "your-api-key",
    baseURL: "https://api.mailchk.io/v1",
    timeout: 30.0
)
let client = try MailchkClient(configuration: config)
```

### Builder Pattern

```swift
let client = try MailchkClient.build { builder in
    builder
        .setAPIKey("your-api-key")
        .setBaseURL("https://api.mailchk.io/v1")
        .setTimeout(45.0)
}
```

### Environment Variables

```swift
// MAILCHK_API_KEY=your-key
// MAILCHK_BASE_URL=https://api.mailchk.io/v1   (optional)
// MAILCHK_TIMEOUT=30                            (optional, seconds)
let client = try MailchkClient.fromEnvironment()
```

## API Reference

### Single Email Validation

`GET /v1/check?email={email}` — authenticated with `X-API-Key` header.

```swift
let result = try await client.validateEmail("user@example.com")

print(result.valid)                // Bool
print(result.disposable)           // Bool
print(result.riskScore)            // RiskScore enum (.low / .medium / .high / .critical)
print(result.deliverabilityScore)  // Int 0–100
print(result.spf)                  // "pass" | "fail" | "none"
print(result.dmarc)                // "pass" | "fail" | "none"
print(result.normalizedEmail)      // Canonical email address
print(result.isAliased)            // Bool
print(result.aliasType ?? "none")  // plus_addressing | dot_variation | subdomain_addressing | provider_alias
```

### Bulk Email Validation

`POST /v1/check/bulk` with body `{"emails": [...]}`.  
Maximum 100 emails per request. Counts are computed client-side.

```swift
let bulk = try await client.validateBulk([
    "user@gmail.com",
    "temp@mailinator.com",
    "invalid@notareal.domain"
])

print(bulk.total)               // 3
print(bulk.valid)               // computed from results
print(bulk.invalid)             // computed from results
print(bulk.disposable)          // computed from results
print(bulk.validPercentage)     // Double 0.0–100.0
print(bulk.disposablePercentage)

// Filtered views
bulk.safeEmails       // valid && (low | medium risk)
bulk.highRiskEmails   // high | critical risk
bulk.disposableEmails
```

### Quick Boolean Helpers

```swift
let isValid       = try await client.isValid("user@example.com")         // Bool
let isDisposable  = try await client.isDisposable("temp@mailinator.com") // Bool
let riskScore     = try await client.getRiskScore("user@example.com")    // String
let score         = try await client.getDeliverabilityScore("u@e.com")   // Int
```

### Completion Handler Variants

For UIKit/AppKit code that cannot use `async/await`:

```swift
client.validateEmail("user@example.com") { result in
    switch result {
    case .success(let r): print(r.valid)
    case .failure(let e): print(e.localizedDescription)
    }
}

client.validateBulk(["a@e.com", "b@e.com"]) { result in
    if case .success(let bulk) = result {
        print("\(bulk.valid)/\(bulk.total) valid")
    }
}
```

### ValidationResult Helper Methods

```swift
result.isSafe                       // valid && risk is low or medium
result.isHighRisk                   // risk is high or critical
result.isDeliverable(threshold: 70) // deliverabilityScore >= threshold (default 50)
result.hasValidAuth                 // spf == "pass" && dmarc == "pass"
result.statusDescription            // "Safe" | "Risky" | "Invalid"
```

## Error Handling

All errors extend `MailchkException`:

| Type | HTTP Status | Notes |
|------|-------------|-------|
| `AuthenticationException` | 401 | Invalid or missing API key |
| `RateLimitException` | 429 | Has `retryAfter: Int?` (seconds from `Retry-After` header) |
| `ValidationException` | 400 | Has `code: String?` from the response body |
| `ApiException` | 5xx | Has `statusCode: Int` |
| `NetworkException` | — | Wraps `URLError` or other transport errors |
| `ConfigurationException` | — | Bad client configuration (empty key, invalid URL) |

```swift
do {
    let result = try await client.validateEmail("user@example.com")
    // use result
} catch let e as AuthenticationException {
    print("Invalid API key: \(e.message)")
} catch let e as RateLimitException {
    if let wait = e.retryAfter { print("Retry in \(wait)s") }
} catch let e as ValidationException {
    print("Bad request: \(e.message) (code: \(e.code ?? "nil"))")
} catch let e as ApiException {
    print("Server error \(e.statusCode): \(e.message)")
} catch let e as NetworkException {
    print("Network error: \(e.underlying.localizedDescription)")
} catch {
    print("Unexpected: \(error)")
}
```

## SwiftUI Integration

```swift
import SwiftUI
import Mailchk

struct SignupView: View {
    @StateObject private var validator = EmailValidator(
        client: try! MailchkClient(apiKey: "your-api-key")
    )
    @State private var email = ""

    var body: some View {
        VStack {
            TextField("Email", text: $email)
                .textFieldStyle(.roundedBorder)
                .emailValidation($email, validator: validator)
                .validationError(from: validator)

            Button("Sign Up") { /* … */ }
                .disabled(validator.validationState != .valid)
        }
    }
}
```

### Validation States

```swift
switch validator.validationState {
case .none:       // No validation yet
case .validating: // Request in flight — show spinner
case .valid:      // isSafe == true
case .risky:      // valid but high risk
case .invalid:    // valid == false
case .error:      // network / API error
}
```

## Validation Result Properties

| Property | Type | Description |
|----------|------|-------------|
| `email` | `String` | Validated email address |
| `domain` | `String` | Email domain |
| `valid` | `Bool` | Whether the email is valid |
| `disposable` | `Bool` | From a disposable provider |
| `scamDomain` | `Bool` | Known scam domain |
| `mxExists` | `Bool` | Domain has MX records |
| `mxRecords` | `[MxRecord]` | Exchange + priority pairs (empty if absent) |
| `blacklistedMx` | `Bool` | MX host on a blacklist |
| `freeEmail` | `Bool` | Free email provider (Gmail, Yahoo…) |
| `didYouMean` | `String?` | Suggested domain correction |
| `riskScore` | `RiskScore` | `.low` / `.medium` / `.high` / `.critical` |
| `riskFactors` | `[String]` | Factors contributing to the risk score |
| `reason` | `String?` | Why the email is invalid (if applicable) |
| `emailProvider` | `String?` | Identified provider name |
| `deliverabilityScore` | `Int` | 0–100 |
| `spf` | `String` | `"pass"` / `"fail"` / `"none"` |
| `dmarc` | `String` | `"pass"` / `"fail"` / `"none"` |
| `normalizedEmail` | `String` | Canonical form of the address |
| `isAliased` | `Bool` | Uses an alias technique |
| `aliasType` | `String?` | `plus_addressing` / `dot_variation` / `subdomain_addressing` / `provider_alias` |

## Requirements

| Requirement | Minimum |
|-------------|---------|
| iOS | 15.0 |
| macOS | 12.0 |
| tvOS | 15.0 |
| watchOS | 8.0 |
| Xcode | 14.0 |
| Swift | 5.7 |

A valid [Mailchk API key](https://mailchk.io) is required.

## Testing

```bash
swift test
```

Tests use a `URLProtocol` stub (`MockURLProtocol`) to intercept all HTTP requests — no network access required. Coverage includes successful single/bulk validation, disposable emails, 401/429/400/500 errors, completion handler variants, and all helper methods.

## Contributing

1. Fork the repository
2. Create a feature branch (`git checkout -b feature/my-feature`)
3. Commit your changes
4. Open a Pull Request

## License

MIT — see [LICENSE](LICENSE).

## Support

- **Documentation**: https://mailchk.io/docs/swift
- **Issues**: https://github.com/mailchk/mailchk-swift/issues
- **Email**: support@mailchk.io
