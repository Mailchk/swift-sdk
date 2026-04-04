// NOTE: The /v1/usage endpoint is not available for API key authentication.
// This file demonstrates common validation patterns as a replacement.

import SwiftUI
import Mailchk

// MARK: - ValidationDashboard

/// Example view showing how to use multiple ValidationResult helper methods.
struct ValidationDashboard: View {
    @State private var email = ""
    @State private var result: ValidationResult?
    @State private var error: MailchkException?
    @State private var isLoading = false

    private let client = try! MailchkClient(apiKey: "your-api-key")

    var body: some View {
        NavigationView {
            Form {
                Section("Email") {
                    TextField("Enter email", text: $email)
                        .autocapitalization(.none)
                        .keyboardType(.emailAddress)

                    Button("Validate") { validate() }
                        .disabled(email.isEmpty || isLoading)
                }

                if let r = result {
                    Section("Result") {
                        LabeledContent("Status", value: r.statusDescription)
                        LabeledContent("Risk Score", value: r.riskScore.description)
                        LabeledContent("Deliverability", value: "\(r.deliverabilityScore)%")
                        LabeledContent("SPF", value: r.spf)
                        LabeledContent("DMARC", value: r.dmarc)
                        LabeledContent("Disposable", value: r.disposable ? "Yes" : "No")
                        LabeledContent("Aliased", value: r.isAliased ? (r.aliasType ?? "yes") : "No")
                        if let suggestion = r.didYouMean {
                            LabeledContent("Did you mean?", value: suggestion)
                        }
                    }

                    Section("Checks") {
                        CheckRow("Safe", r.isSafe)
                        CheckRow("High Risk", r.isHighRisk)
                        CheckRow("Deliverable (80%)", r.isDeliverable(threshold: 80))
                        CheckRow("Valid Auth (SPF+DMARC)", r.hasValidAuth)
                    }
                }

                if let e = error {
                    Section("Error") {
                        Text(e.message).foregroundColor(.red)
                    }
                }
            }
            .navigationTitle("Email Validator")
        }
    }

    private func validate() {
        isLoading = true
        result = nil
        error = nil

        client.validateEmail(email) { outcome in
            DispatchQueue.main.async {
                isLoading = false
                switch outcome {
                case .success(let r): result = r
                case .failure(let e): error = e as? MailchkException
                    ?? MailchkException(message: e.localizedDescription)
                }
            }
        }
    }
}

private struct CheckRow: View {
    let label: String
    let value: Bool

    init(_ label: String, _ value: Bool) {
        self.label = label
        self.value = value
    }

    var body: some View {
        HStack {
            Text(label)
            Spacer()
            Image(systemName: value ? "checkmark.circle.fill" : "xmark.circle.fill")
                .foregroundColor(value ? .green : .red)
        }
    }
}
