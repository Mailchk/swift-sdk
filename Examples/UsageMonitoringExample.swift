import SwiftUI
import Mailchk

/// Example SwiftUI view for monitoring API usage
struct UsageMonitoringExample: View {
    
    // MARK: - Properties
    
    @StateObject private var usageMonitor = UsageMonitor(
        client: try! MailchkClient(apiKey: "your-api-key-here")
    )
    
    // MARK: - Body
    
    var body: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    if usageMonitor.isLoading {
                        loadingView
                    } else if let error = usageMonitor.error {
                        errorView(error)
                    } else if let usage = usageMonitor.usage {
                        usageView(usage)
                    }
                }
                .padding()
            }
            .navigationTitle("API Usage")
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Refresh") {
                        Task {
                            await usageMonitor.loadUsage()
                        }
                    }
                }
            }
            .task {
                await usageMonitor.loadUsage()
            }
        }
    }
    
    // MARK: - View Components
    
    private var loadingView: some View {
        VStack(spacing: 16) {
            ProgressView()
                .scaleEffect(1.5)
            Text("Loading usage data...")
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
    private func errorView(_ error: MailchkError) -> some View {
        VStack(spacing: 16) {
            Image(systemName: "exclamationmark.triangle.fill")
                .font(.largeTitle)
                .foregroundColor(.red)
            
            Text("Failed to Load Usage")
                .font(.headline)
            
            Text(error.localizedDescription)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
            
            Button("Retry") {
                Task {
                    await usageMonitor.loadUsage()
                }
            }
            .buttonStyle(.borderedProminent)
        }
        .padding()
    }
    
    private func usageView(_ usage: UsageInfo) -> some View {
        VStack(spacing: 20) {
            // Plan Header
            planHeaderView(usage)
            
            // Usage Statistics
            usageStatisticsView(usage)
            
            // Progress Ring
            usageProgressView(usage)
            
            // Reset Information
            if let resetTime = usage.resetDateTime {
                resetInfoView(resetTime, daysUntil: usage.daysUntilReset)
            }
            
            // Warnings
            warningsView(usage)
        }
    }
    
    private func planHeaderView(_ usage: UsageInfo) -> some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: "crown.fill")
                    .foregroundColor(.yellow)
                Text(usage.plan.capitalized)
                    .font(.title2)
                    .fontWeight(.semibold)
            }
            
            Text("Current Plan")
                .font(.caption)
                .foregroundColor(.secondary)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(12)
    }
    
    private func usageStatisticsView(_ usage: UsageInfo) -> some View {
        VStack(spacing: 16) {
            HStack {
                usageStatCard(
                    title: "Used",
                    value: "\(usage.used)",
                    subtitle: "API calls",
                    color: .blue
                )
                
                usageStatCard(
                    title: "Remaining",
                    value: "\(usage.remaining)",
                    subtitle: "API calls",
                    color: .green
                )
            }
            
            HStack {
                usageStatCard(
                    title: "Limit",
                    value: "\(usage.limit)",
                    subtitle: "per month",
                    color: .secondary
                )
                
                usageStatCard(
                    title: "Usage",
                    value: String(format: "%.1f%%", usage.percentageUsed),
                    subtitle: "of quota",
                    color: usagePercentageColor(usage.percentageUsed)
                )
            }
        }
    }
    
    private func usageStatCard(
        title: String,
        value: String,
        subtitle: String,
        color: Color
    ) -> some View {
        VStack(spacing: 4) {
            Text(title)
                .font(.caption)
                .foregroundColor(.secondary)
            
            Text(value)
                .font(.title3)
                .fontWeight(.semibold)
                .foregroundColor(color)
            
            Text(subtitle)
                .font(.caption2)
                .foregroundColor(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(8)
        .shadow(radius: 2)
    }
    
    private func usageProgressView(_ usage: UsageInfo) -> some View {
        VStack(spacing: 12) {
            ZStack {
                Circle()
                    .stroke(Color(.systemGray5), lineWidth: 8)
                    .frame(width: 120, height: 120)
                
                Circle()
                    .trim(from: 0, to: usage.percentageUsed / 100)
                    .stroke(
                        usagePercentageColor(usage.percentageUsed),
                        style: StrokeStyle(lineWidth: 8, lineCap: .round)
                    )
                    .frame(width: 120, height: 120)
                    .rotationEffect(.degrees(-90))
                    .animation(.easeInOut(duration: 1), value: usage.percentageUsed)
                
                VStack(spacing: 2) {
                    Text(String(format: "%.0f%%", usage.percentageUsed))
                        .font(.title2)
                        .fontWeight(.bold)
                    
                    Text("Used")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Text(usage.usageStatus.description)
                .font(.subheadline)
                .foregroundColor(Color(usage.usageStatus.colorName))
                .fontWeight(.medium)
        }
        .padding()
        .background(Color(.systemGray6))
        .cornerRadius(16)
    }
    
    private func resetInfoView(_ resetTime: Date, daysUntil: Int?) -> some View {
        VStack(spacing: 8) {
            HStack(spacing: 8) {
                Image(systemName: "calendar.circle.fill")
                    .foregroundColor(.blue)
                
                Text("Quota Reset")
                    .font(.headline)
                
                Spacer()
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text("Resets: \(resetTime, style: .date) at \(resetTime, style: .time)")
                    .font(.subheadline)
                
                if let days = daysUntil {
                    Text("\(days) day\(days == 1 ? "" : "s") remaining")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(12)
        .shadow(radius: 2)
    }
    
    private func warningsView(_ usage: UsageInfo) -> some View {
        VStack(spacing: 12) {
            if usage.isQuotaExhausted {
                warningCard(
                    icon: "exclamationmark.triangle.fill",
                    title: "Quota Exhausted",
                    message: "You've reached your API limit for this month.",
                    color: .red
                )
            } else if usage.isQuotaNearlyExhausted() {
                warningCard(
                    icon: "exclamationmark.triangle",
                    title: "Quota Nearly Exhausted",
                    message: "You're approaching your API limit. Consider upgrading your plan.",
                    color: .orange
                )
            }
        }
    }
    
    private func warningCard(
        icon: String,
        title: String,
        message: String,
        color: Color
    ) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(color)
                
                Text(message)
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding()
        .background(color.opacity(0.1))
        .cornerRadius(8)
    }
    
    // MARK: - Helper Methods
    
    private func usagePercentageColor(_ percentage: Double) -> Color {
        if percentage >= 90 {
            return .red
        } else if percentage >= 75 {
            return .orange
        } else if percentage >= 50 {
            return .yellow
        } else {
            return .green
        }
    }
}

// MARK: - UsageMonitor

@MainActor
class UsageMonitor: ObservableObject {
    @Published var usage: UsageInfo?
    @Published var isLoading: Bool = false
    @Published var error: MailchkError?
    
    private let client: MailchkClient
    
    init(client: MailchkClient) {
        self.client = client
    }
    
    func loadUsage() async {
        isLoading = true
        error = nil
        
        do {
            let usageInfo = try await client.getUsage()
            usage = usageInfo
        } catch {
            if let mailchkError = error as? MailchkError {
                self.error = mailchkError
            } else {
                self.error = .unknown(message: error.localizedDescription)
            }
        }
        
        isLoading = false
    }
}

// MARK: - Color Extension

extension Color {
    init(_ colorName: String) {
        switch colorName {
        case "red": self = .red
        case "orange": self = .orange
        case "yellow": self = .yellow
        case "green": self = .green
        default: self = .gray
        }
    }
}

// MARK: - Preview

struct UsageMonitoringExample_Previews: PreviewProvider {
    static var previews: some View {
        UsageMonitoringExample()
    }
}