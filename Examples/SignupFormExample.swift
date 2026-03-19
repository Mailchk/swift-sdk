import SwiftUI
import Mailchk

/// Example SwiftUI signup form with email validation
struct SignupFormExample: View {
    
    // MARK: - Properties
    
    @StateObject private var emailValidator = EmailValidator(
        client: try! MailchkClient(apiKey: "your-api-key-here")
    )
    
    @State private var name: String = ""
    @State private var email: String = ""
    @State private var password: String = ""
    @State private var isSubmitting: Bool = false
    @State private var showAlert: Bool = false
    @State private var alertMessage: String = ""
    
    // MARK: - Body
    
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                headerSection
                formFields
                signupButton
                Spacer()
            }
            .padding()
            .navigationTitle("Sign Up")
            .alert("Sign Up", isPresented: $showAlert) {
                Button("OK") { }
            } message: {
                Text(alertMessage)
            }
        }
    }
    
    // MARK: - View Components
    
    private var headerSection: some View {
        VStack(spacing: 8) {
            Image(systemName: "person.circle.fill")
                .font(.system(size: 60))
                .foregroundColor(.blue)
            
            Text("Create Account")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Enter your details to get started")
                .font(.subheadline)
                .foregroundColor(.secondary)
        }
        .padding(.bottom)
    }
    
    private var formFields: some View {
        VStack(spacing: 16) {
            // Name Field
            VStack(alignment: .leading, spacing: 4) {
                Text("Full Name")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                TextField("Enter your name", text: $name)
                    .textFieldStyle(.roundedBorder)
                    .textContentType(.name)
            }
            
            // Email Field with Validation
            VStack(alignment: .leading, spacing: 4) {
                Text("Email Address")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                TextField("Enter your email", text: $email)
                    .textFieldStyle(.roundedBorder)
                    .textContentType(.emailAddress)
                    .keyboardType(.emailAddress)
                    .autocapitalization(.none)
                    .emailValidation($email, validator: emailValidator)
                    .validationError(from: emailValidator)
            }
            
            // Email Validation Details
            if let result = emailValidator.lastResult {
                emailValidationDetails(result: result)
            }
            
            // Password Field
            VStack(alignment: .leading, spacing: 4) {
                Text("Password")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                SecureField("Create a password", text: $password)
                    .textFieldStyle(.roundedBorder)
                    .textContentType(.newPassword)
            }
        }
    }
    
    private func emailValidationDetails(result: ValidationResult) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: result.isSafe ? "checkmark.shield.fill" : "exclamationmark.shield.fill")
                    .foregroundColor(result.isSafe ? .green : .orange)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Email Analysis")
                        .font(.caption)
                        .fontWeight(.medium)
                    
                    Text(result.statusDescription)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
                
                Text("\(result.deliverabilityScore)%")
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(deliverabilityColor(score: result.deliverabilityScore))
            }
            
            if result.disposable {
                HStack(spacing: 4) {
                    Image(systemName: "clock.circle.fill")
                        .foregroundColor(.orange)
                        .font(.caption)
                    
                    Text("Temporary email provider detected")
                        .font(.caption2)
                        .foregroundColor(.orange)
                }
            }
            
            if let provider = result.emailProvider {
                HStack(spacing: 4) {
                    Image(systemName: "building.2.fill")
                        .foregroundColor(.secondary)
                        .font(.caption)
                    
                    Text("Provider: \(provider)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(8)
        .transition(.opacity.combined(with: .move(edge: .top)))
        .animation(.easeInOut(duration: 0.3), value: result.email)
    }
    
    private var signupButton: some View {
        Button(action: handleSignup) {
            HStack {
                if isSubmitting {
                    ProgressView()
                        .scaleEffect(0.8)
                        .foregroundColor(.white)
                } else {
                    Text("Create Account")
                }
            }
            .frame(maxWidth: .infinity)
            .padding()
            .background(signupButtonBackground)
            .foregroundColor(.white)
            .cornerRadius(8)
        }
        .disabled(!canSubmit)
        .animation(.easeInOut(duration: 0.2), value: canSubmit)
    }
    
    // MARK: - Computed Properties
    
    private var canSubmit: Bool {
        !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !email.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty &&
        !password.isEmpty &&
        emailValidator.validationState == .valid &&
        !isSubmitting
    }
    
    private var signupButtonBackground: Color {
        canSubmit ? .blue : .gray
    }
    
    // MARK: - Helper Methods
    
    private func deliverabilityColor(score: Int) -> Color {
        if score >= 80 {
            return .green
        } else if score >= 60 {
            return .orange
        } else {
            return .red
        }
    }
    
    private func handleSignup() {
        guard canSubmit else { return }
        
        isSubmitting = true
        
        // Simulate API call
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
            isSubmitting = false
            
            if let result = emailValidator.lastResult, result.isSafe {
                alertMessage = "Account created successfully! Welcome, \(name)!"
            } else {
                alertMessage = "There was an issue with your email address. Please try a different email."
            }
            
            showAlert = true
        }
    }
}

// MARK: - Preview

struct SignupFormExample_Previews: PreviewProvider {
    static var previews: some View {
        SignupFormExample()
    }
}

// MARK: - Alternative Simplified Form

/// Simplified signup form example
struct SimpleSignupForm: View {
    @StateObject private var emailValidator = EmailValidator(
        client: try! MailchkClient(apiKey: "your-api-key-here")
    )
    
    @State private var email: String = ""
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Newsletter Signup")
                .font(.title2)
                .fontWeight(.semibold)
            
            TextField("Enter your email", text: $email)
                .textFieldStyle(.roundedBorder)
                .emailValidation($email, validator: emailValidator)
                .validationError(from: emailValidator)
            
            Button("Subscribe") {
                // Handle subscription
            }
            .buttonStyle(.borderedProminent)
            .disabled(emailValidator.validationState != .valid)
        }
        .padding()
    }
}

// MARK: - Business Rules Example

/// Example showing custom validation rules for business requirements
struct BusinessSignupForm: View {
    @StateObject private var emailValidator = EmailValidator(
        client: try! MailchkClient(apiKey: "your-api-key-here")
    )
    
    @State private var email: String = ""
    @State private var validationMessage: String = ""
    @State private var canProceed: Bool = false
    
    var body: some View {
        VStack(spacing: 16) {
            Text("Enterprise Signup")
                .font(.title2)
                .fontWeight(.semibold)
            
            TextField("Work Email", text: $email)
                .textFieldStyle(.roundedBorder)
                .emailValidation($email, validator: emailValidator, showValidation: false)
                .onChange(of: emailValidator.lastResult) { result in
                    updateValidationStatus(result)
                }
            
            if !validationMessage.isEmpty {
                Text(validationMessage)
                    .font(.caption)
                    .foregroundColor(canProceed ? .green : .red)
                    .multilineTextAlignment(.center)
            }
            
            Button("Continue") {
                // Handle business signup
            }
            .buttonStyle(.borderedProminent)
            .disabled(!canProceed)
        }
        .padding()
    }
    
    private func updateValidationStatus(_ result: ValidationResult?) {
        guard let result = result else {
            validationMessage = ""
            canProceed = false
            return
        }
        
        // Business rules for enterprise signup
        if !result.valid {
            validationMessage = "Please enter a valid email address"
            canProceed = false
        } else if result.disposable {
            validationMessage = "Disposable email addresses are not allowed for business accounts"
            canProceed = false
        } else if result.freeEmail {
            validationMessage = "Please use your work email address"
            canProceed = false
        } else if result.deliverabilityScore < 70 {
            validationMessage = "Email address may not be deliverable"
            canProceed = false
        } else if result.isHighRisk {
            validationMessage = "Email address failed security checks"
            canProceed = false
        } else {
            validationMessage = "✓ Email verified and approved"
            canProceed = true
        }
    }
}