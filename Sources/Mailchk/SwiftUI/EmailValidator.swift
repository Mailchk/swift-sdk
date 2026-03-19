import SwiftUI
import Combine

// MARK: - EmailValidator

/// ObservableObject for handling email validation in SwiftUI
@MainActor
public final class EmailValidator: ObservableObject {
    
    // MARK: - Published Properties
    
    /// Current validation state
    @Published public var validationState: EmailValidationState = .none
    
    /// Most recent validation result
    @Published public var lastResult: ValidationResult?
    
    /// Whether validation is currently in progress
    @Published public var isValidating: Bool = false
    
    /// Current error, if any
    @Published public var error: MailchkError?
    
    // MARK: - Private Properties
    
    private let client: MailchkClient
    private var validationTask: Task<Void, Never>?
    private var debounceTimer: Timer?
    
    /// Debounce delay for automatic validation
    public var debounceDelay: TimeInterval = 0.5
    
    /// Whether to validate automatically as user types
    public var autoValidate: Bool = true
    
    // MARK: - Initialization
    
    /// Create a new email validator
    /// - Parameter client: Mailchk client for validation
    public init(client: MailchkClient) {
        self.client = client
    }
    
    deinit {
        validationTask?.cancel()
        debounceTimer?.invalidate()
    }
}

// MARK: - Validation Methods

public extension EmailValidator {
    /// Validate an email address immediately
    /// - Parameter email: Email to validate
    func validateEmail(_ email: String) {
        // Cancel any existing validation
        validationTask?.cancel()
        debounceTimer?.invalidate()
        
        guard !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            validationState = .none
            lastResult = nil
            error = nil
            isValidating = false
            return
        }
        
        isValidating = true
        validationState = .validating
        error = nil
        
        validationTask = Task { [weak self] in
            do {
                let result = try await client.validateEmail(email)
                
                await MainActor.run { [weak self] in
                    guard let self = self, !Task.isCancelled else { return }
                    
                    self.lastResult = result
                    self.isValidating = false
                    self.error = nil
                    
                    if result.isSafe {
                        self.validationState = .valid
                    } else if result.valid {
                        self.validationState = .risky
                    } else {
                        self.validationState = .invalid
                    }
                }
            } catch {
                await MainActor.run { [weak self] in
                    guard let self = self, !Task.isCancelled else { return }
                    
                    self.isValidating = false
                    self.validationState = .error
                    
                    if let mailchkError = error as? MailchkError {
                        self.error = mailchkError
                    } else {
                        self.error = .unknown(message: error.localizedDescription)
                    }
                }
            }
        }
    }
    
    /// Validate with debouncing (useful for text field changes)
    /// - Parameter email: Email to validate
    func validateWithDebounce(_ email: String) {
        guard autoValidate else { return }
        
        // Cancel existing timer
        debounceTimer?.invalidate()
        
        // Cancel existing validation
        validationTask?.cancel()
        
        guard !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            validationState = .none
            lastResult = nil
            error = nil
            isValidating = false
            return
        }
        
        // Start new timer
        debounceTimer = Timer.scheduledTimer(withTimeInterval: debounceDelay, repeats: false) { [weak self] _ in
            self?.validateEmail(email)
        }
    }
    
    /// Cancel any ongoing validation
    func cancelValidation() {
        validationTask?.cancel()
        debounceTimer?.invalidate()
        isValidating = false
        if validationState == .validating {
            validationState = .none
        }
    }
    
    /// Reset validation state
    func reset() {
        cancelValidation()
        validationState = .none
        lastResult = nil
        error = nil
    }
}

// MARK: - EmailValidationState

/// Represents the current state of email validation
public enum EmailValidationState: Equatable {
    /// No validation performed
    case none
    
    /// Validation in progress
    case validating
    
    /// Email is valid and safe
    case valid
    
    /// Email is valid but risky
    case risky
    
    /// Email is invalid
    case invalid
    
    /// Validation error occurred
    case error
    
    /// User-friendly description
    public var description: String {
        switch self {
        case .none:
            return ""
        case .validating:
            return "Validating..."
        case .valid:
            return "Valid email"
        case .risky:
            return "Risky email"
        case .invalid:
            return "Invalid email"
        case .error:
            return "Validation error"
        }
    }
    
    /// Color for UI display
    public var color: Color {
        switch self {
        case .none, .validating:
            return .secondary
        case .valid:
            return .green
        case .risky:
            return .orange
        case .invalid, .error:
            return .red
        }
    }
    
    /// SF Symbol name for icon
    public var iconName: String {
        switch self {
        case .none:
            return "envelope"
        case .validating:
            return "ellipsis.circle"
        case .valid:
            return "checkmark.circle.fill"
        case .risky:
            return "exclamationmark.triangle.fill"
        case .invalid:
            return "xmark.circle.fill"
        case .error:
            return "exclamationmark.circle.fill"
        }
    }
}

// MARK: - SwiftUI View Extensions

public extension View {
    /// Add email validation to a text field
    /// - Parameters:
    ///   - email: Binding to email text
    ///   - validator: Email validator instance
    ///   - showValidation: Whether to show validation UI
    /// - Returns: Modified view with validation
    func emailValidation(
        _ email: Binding<String>,
        validator: EmailValidator,
        showValidation: Bool = true
    ) -> some View {
        self
            .onChange(of: email.wrappedValue) { newValue in
                validator.validateWithDebounce(newValue)
            }
            .overlay(alignment: .trailing) {
                if showValidation && validator.validationState != .none {
                    HStack(spacing: 4) {
                        if validator.isValidating {
                            ProgressView()
                                .scaleEffect(0.8)
                        } else {
                            Image(systemName: validator.validationState.iconName)
                                .foregroundColor(validator.validationState.color)
                        }
                    }
                    .padding(.trailing, 8)
                }
            }
    }
    
    /// Add validation error display below a view
    /// - Parameter validator: Email validator instance
    /// - Returns: Modified view with error display
    func validationError(from validator: EmailValidator) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            self
            
            if let error = validator.error {
                Text(error.localizedDescription)
                    .font(.caption)
                    .foregroundColor(.red)
                    .transition(.opacity)
            } else if validator.validationState == .risky,
                      let result = validator.lastResult {
                HStack(spacing: 4) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    Text("Risk: \(result.riskScore.description)")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
                .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: validator.error)
        .animation(.easeInOut(duration: 0.2), value: validator.validationState)
    }
}