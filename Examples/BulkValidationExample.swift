import SwiftUI
import Mailchk

/// Example SwiftUI app for bulk email validation
struct BulkValidationExample: View {
    
    // MARK: - Properties
    
    @StateObject private var bulkValidator = BulkEmailValidator(
        client: try! MailchkClient(apiKey: "your-api-key-here")
    )
    
    @State private var emailText: String = ""
    @State private var showingFilters: Bool = false
    
    // MARK: - Body
    
    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                inputSection
                
                if bulkValidator.isValidating {
                    validationProgressView
                } else if let result = bulkValidator.result {
                    resultsView(result)
                } else {
                    emptyStateView
                }
            }
            .navigationTitle("Bulk Validation")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    if bulkValidator.result != nil {
                        Button("Filters") {
                            showingFilters.toggle()
                        }
                    }
                }
            }
            .sheet(isPresented: $showingFilters) {
                if let result = bulkValidator.result {
                    FilteredResultsView(result: result)
                }
            }
        }
    }
    
    // MARK: - View Components
    
    private var inputSection: some View {
        VStack(spacing: 16) {
            VStack(alignment: .leading, spacing: 8) {
                Text("Email Addresses")
                    .font(.headline)
                
                Text("Enter up to 100 email addresses, one per line")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                ZStack(alignment: .topLeading) {
                    if emailText.isEmpty {
                        Text("user1@example.com\nuser2@gmail.com\nuser3@tempmail.com")
                            .foregroundColor(.secondary.opacity(0.6))
                            .padding(.horizontal, 8)
                            .padding(.vertical, 12)
                    }
                    
                    TextEditor(text: $emailText)
                        .frame(minHeight: 120)
                        .overlay(
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color(.systemGray4), lineWidth: 1)
                        )
                }
            }
            
            HStack {
                Button("Clear") {
                    emailText = ""
                    bulkValidator.clearResults()
                }
                .buttonStyle(.bordered)
                .disabled(emailText.isEmpty)
                
                Spacer()
                
                Button("Validate Emails") {
                    validateEmails()
                }
                .buttonStyle(.borderedProminent)
                .disabled(emailText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || bulkValidator.isValidating)
            }
        }
        .padding()
        .background(Color(.systemGray6))
    }
    
    private var validationProgressView: some View {
        VStack(spacing: 20) {
            ProgressView()
                .scaleEffect(1.5)
            
            Text("Validating \(emailCount) email\(emailCount == 1 ? "" : "s")...")
                .font(.headline)
            
            Text("This may take a few seconds")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
    
    private func resultsView(_ result: BulkValidationResult) -> some View {
        VStack(spacing: 0) {
            // Summary Header
            summaryHeaderView(result)
            
            // Results List
            resultsList(result)
        }
    }
    
    private func summaryHeaderView(_ result: BulkValidationResult) -> some View {
        VStack(spacing: 16) {
            // Statistics Cards
            HStack(spacing: 12) {
                statCard(
                    title: "Total",
                    value: "\(result.total)",
                    color: .blue
                )
                
                statCard(
                    title: "Valid",
                    value: "\(result.valid)",
                    subtitle: String(format: "%.1f%%", result.validPercentage),
                    color: .green
                )
                
                statCard(
                    title: "Invalid",
                    value: "\(result.invalid)",
                    subtitle: String(format: "%.1f%%", result.invalidPercentage),
                    color: .red
                )
                
                statCard(
                    title: "Risky",
                    value: "\(result.highRiskEmails.count)",
                    color: .orange
                )
            }
            
            // Progress Bar
            VStack(spacing: 8) {
                HStack {
                    Text("Validation Summary")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Spacer()
                }
                
                GeometryReader { geometry in
                    HStack(spacing: 2) {
                        Rectangle()
                            .fill(Color.green)
                            .frame(width: geometry.size.width * (result.validPercentage / 100))
                        
                        Rectangle()
                            .fill(Color.orange)
                            .frame(width: geometry.size.width * (Double(result.highRiskEmails.count) / Double(result.total)))
                        
                        Rectangle()
                            .fill(Color.red)
                            .frame(width: geometry.size.width * (result.invalidPercentage / 100))
                        
                        Rectangle()
                            .fill(Color(.systemGray5))
                            .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 8)
                .cornerRadius(4)
            }
        }
        .padding()
        .background(Color(.systemGray6))
    }
    
    private func statCard(
        title: String,
        value: String,
        subtitle: String? = nil,
        color: Color
    ) -> some View {
        VStack(spacing: 4) {
            Text(value)
                .font(.title3)
                .fontWeight(.bold)
                .foregroundColor(color)
            
            Text(title)
                .font(.caption2)
                .foregroundColor(.secondary)
            
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.caption2)
                    .foregroundColor(color)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
        .background(Color(.systemBackground))
        .cornerRadius(8)
    }
    
    private func resultsList(_ result: BulkValidationResult) -> some View {
        List {
            ForEach(Array(result.results.enumerated()), id: \.offset) { index, emailResult in
                EmailResultRow(result: emailResult)
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 20) {
            Image(systemName: "envelope.badge.checkmark")
                .font(.system(size: 60))
                .foregroundColor(.secondary)
            
            Text("Bulk Email Validation")
                .font(.title2)
                .fontWeight(.semibold)
            
            Text("Enter email addresses above to validate them in bulk. You can validate up to 100 emails at once.")
                .font(.subheadline)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
                .padding(.horizontal)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(Color(.systemBackground))
    }
    
    // MARK: - Computed Properties
    
    private var emailCount: Int {
        emailText.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .count
    }
    
    // MARK: - Methods
    
    private func validateEmails() {
        let emails = emailText.components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        
        Task {
            await bulkValidator.validateEmails(emails)
        }
    }
}

// MARK: - EmailResultRow

struct EmailResultRow: View {
    let result: ValidationResult
    
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                statusIcon
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(result.email)
                        .font(.subheadline)
                        .fontWeight(.medium)
                    
                    Text(result.statusDescription)
                        .font(.caption)
                        .foregroundColor(statusColor)
                }
                
                Spacer()
                
                if result.valid {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("\(result.deliverabilityScore)%")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(deliverabilityColor)
                        
                        Text("deliverable")
                            .font(.caption2)
                            .foregroundColor(.secondary)
                    }
                }
            }
            
            if !result.riskFactors.isEmpty {
                Text("Risk factors: \(result.riskFactors.joined(separator: ", "))")
                    .font(.caption2)
                    .foregroundColor(.orange)
            }
            
            if let reason = result.reason {
                Text("Reason: \(reason)")
                    .font(.caption2)
                    .foregroundColor(.red)
            }
        }
        .padding(.vertical, 4)
    }
    
    private var statusIcon: some View {
        Image(systemName: iconName)
            .foregroundColor(statusColor)
            .frame(width: 20)
    }
    
    private var iconName: String {
        if result.isSafe {
            return "checkmark.circle.fill"
        } else if result.valid && result.isHighRisk {
            return "exclamationmark.triangle.fill"
        } else {
            return "xmark.circle.fill"
        }
    }
    
    private var statusColor: Color {
        if result.isSafe {
            return .green
        } else if result.valid && result.isHighRisk {
            return .orange
        } else {
            return .red
        }
    }
    
    private var deliverabilityColor: Color {
        if result.deliverabilityScore >= 80 {
            return .green
        } else if result.deliverabilityScore >= 60 {
            return .orange
        } else {
            return .red
        }
    }
}

// MARK: - FilteredResultsView

struct FilteredResultsView: View {
    let result: BulkValidationResult
    @Environment(\.presentationMode) var presentationMode
    
    var body: some View {
        NavigationView {
            List {
                Section("Safe Emails (\(result.safeEmails.count))") {
                    ForEach(result.safeEmails, id: \.email) { emailResult in
                        EmailResultRow(result: emailResult)
                    }
                }
                
                Section("Risky Emails (\(result.highRiskEmails.count))") {
                    ForEach(result.highRiskEmails, id: \.email) { emailResult in
                        EmailResultRow(result: emailResult)
                    }
                }
                
                Section("Invalid Emails (\(result.invalidEmails.count))") {
                    ForEach(result.invalidEmails, id: \.email) { emailResult in
                        EmailResultRow(result: emailResult)
                    }
                }
                
                Section("Disposable Emails (\(result.disposableEmails.count))") {
                    ForEach(result.disposableEmails, id: \.email) { emailResult in
                        EmailResultRow(result: emailResult)
                    }
                }
            }
            .navigationTitle("Filtered Results")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Done") {
                        presentationMode.wrappedValue.dismiss()
                    }
                }
            }
        }
    }
}

// MARK: - BulkEmailValidator

@MainActor
class BulkEmailValidator: ObservableObject {
    @Published var result: BulkValidationResult?
    @Published var isValidating: Bool = false
    @Published var error: MailchkError?
    
    private let client: MailchkClient
    
    init(client: MailchkClient) {
        self.client = client
    }
    
    func validateEmails(_ emails: [String]) async {
        guard !emails.isEmpty else { return }
        
        isValidating = true
        error = nil
        
        do {
            let validationResult = try await client.validateEmails(emails)
            result = validationResult
        } catch {
            if let mailchkError = error as? MailchkError {
                self.error = mailchkError
            } else {
                self.error = .unknown(message: error.localizedDescription)
            }
        }
        
        isValidating = false
    }
    
    func clearResults() {
        result = nil
        error = nil
    }
}

// MARK: - Preview

struct BulkValidationExample_Previews: PreviewProvider {
    static var previews: some View {
        BulkValidationExample()
    }
}