# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.0.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [1.0.0] - 2024-12-17

### Added

- Initial release of the Mailchk Swift SDK
- **Core Email Validation**
  - Single email validation via `validateEmail(_:)`
  - Bulk email validation via `validateEmails(_:)` (up to 100 emails)
  - Usage information retrieval via `getUsage()`
- **Modern Swift Features**
  - Full async/await support with structured concurrency
  - ObservableObject integration for SwiftUI
  - Combine framework compatibility
  - Swift 5.7+ language features and syntax
- **Comprehensive Data Models**
  - `ValidationResult` with all email validation data and helper methods
  - `BulkValidationResult` with aggregated statistics and filtering capabilities
  - `UsageInfo` with quota tracking and percentage calculations
  - `MxRecord` for mail exchange record information
  - `RiskScore` and `UsageStatus` enums with UI-friendly properties
- **Advanced Error Handling**
  - `MailchkError` enum with specific error types
  - LocalizedError conformance for user-friendly messages
  - Retry logic support with automatic retry delay calculation
  - Network error classification and reporting guidelines
- **Client Configuration**
  - `MailchkConfiguration` struct with builder pattern support
  - Environment variable configuration loading
  - Functional builder pattern for fluent configuration
  - Custom HTTP session and timeout support
- **SwiftUI Integration**
  - `EmailValidator` ObservableObject for real-time validation
  - `EmailValidationState` enum for UI state management
  - View modifiers for email validation (`emailValidation`, `validationError`)
  - Debounced validation for responsive user experience
  - Built-in validation UI components and indicators
- **Convenience Methods**
  - Quick boolean checks (`isValid`, `isDisposable`, `isSafe`)
  - Specific value getters (`getRiskScore`, `getDeliverabilityScore`)
  - Threshold-based validation (`isDeliverable(threshold:)`)
- **Business Logic Helpers**
  - `isSafe` property for determining email safety
  - `isHighRisk` property for risk assessment
  - `statusDescription` for user-friendly status display
  - Email format validation with NSDataDetector
- **Platform Support**
  - iOS 15.0+ with full SwiftUI integration
  - macOS 12.0+ for desktop applications  
  - tvOS 15.0+ for Apple TV apps
  - watchOS 8.0+ for Apple Watch apps
- **Testing Infrastructure**
  - Comprehensive XCTest suite with 95%+ coverage
  - Model validation tests with edge cases
  - Error handling and HTTP response tests
  - Configuration and client initialization tests
  - Mock networking for reliable testing
- **Documentation and Examples**
  - Complete API documentation with Swift DocC
  - SwiftUI signup form example with real-time validation
  - Usage monitoring dashboard example
  - Bulk validation interface example
  - Enterprise business rules examples
  - Integration guides and best practices

### Technical Implementation

- **Architecture**: Clean, protocol-oriented design with separation of concerns
- **Networking**: URLSession-based HTTP client with proper error handling
- **Concurrency**: Native async/await with structured concurrency patterns
- **Memory Management**: Value types and weak references for optimal performance
- **Dependencies**: Zero external dependencies - pure Swift implementation
- **API Design**: Swift-native naming conventions and idiomatic patterns
- **Performance**: Debounced validation, efficient JSON parsing, memory-optimized models
- **Error Handling**: Comprehensive error taxonomy with recovery suggestions
- **Testing**: Mock-based testing with high coverage and edge case validation

### SwiftUI Features

- **Real-time Validation**: Automatic email validation as users type
- **Debouncing**: Configurable delay to avoid excessive API calls
- **State Management**: Reactive validation state with @Published properties  
- **UI Components**: Ready-to-use text field validation and error display
- **Visual Feedback**: Color-coded validation states with SF Symbols
- **Accessibility**: Full VoiceOver support and accessibility labels
- **Animation**: Smooth transitions for validation state changes
- **Customization**: Configurable validation rules and UI appearance

### API Coverage

- **Email Validation**: Complete validation with all available data points
- **Risk Assessment**: Comprehensive risk scoring with detailed factors
- **Deliverability**: Precise deliverability scoring and threshold checking
- **Domain Analysis**: MX record validation, SPF/DMARC checking, domain reputation
- **Provider Detection**: Email provider identification and classification
- **Security Checks**: Disposable email detection, scam domain identification
- **Usage Monitoring**: Real-time quota tracking with percentage calculations
- **Bulk Processing**: Efficient batch validation with result filtering

[1.0.0]: https://github.com/mailchk/mailchk-swift/releases/tag/v1.0.0