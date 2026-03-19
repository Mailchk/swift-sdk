import Foundation

// MARK: - MxRecord

/// Represents an MX record for a domain
public struct MxRecord: Codable, Equatable, Hashable {
    /// Mail exchange server hostname
    public let exchange: String
    
    /// Priority value (lower values have higher priority)
    public let priority: Int
    
    public init(exchange: String, priority: Int) {
        self.exchange = exchange
        self.priority = priority
    }
}

// MARK: - ValidationResult

/// Represents the result of email validation
public struct ValidationResult: Codable, Equatable {
    /// The validated email address
    public let email: String
    
    /// The email domain
    public let domain: String
    
    /// Whether the email is valid
    public let valid: Bool
    
    /// Whether it's a disposable/temporary email
    public let disposable: Bool
    
    /// Whether the domain is a known scam domain
    public let scamDomain: Bool
    
    /// Whether the domain has MX records
    public let mxExists: Bool
    
    /// MX records with exchange and priority
    public let mxRecords: [MxRecord]
    
    /// Whether MX host is on a blacklist
    public let blacklistedMx: Bool
    
    /// Whether it's a free email provider (Gmail, Yahoo, etc.)
    public let freeEmail: Bool
    
    /// Suggested correction for misspelled domains
    public let didYouMean: String?
    
    /// Risk level: low, medium, high, or critical
    public let riskScore: RiskScore
    
    /// Specific reasons contributing to the risk score
    public let riskFactors: [String]
    
    /// Reason if the email is invalid
    public let reason: String?
    
    /// Identified email provider name
    public let emailProvider: String?
    
    /// Deliverability score from 0-100
    public let deliverabilityScore: Int
    
    /// SPF record status: pass, fail, or none
    public let spf: String
    
    /// DMARC record status: pass, fail, or none
    public let dmarc: String
    
    /// Canonical/normalized form of the email
    public let normalizedEmail: String
    
    /// Whether the email uses an alias
    public let isAliased: Bool
    
    /// Alias type: plus_addressing, dot_variation, etc.
    public let aliasType: String?
    
    // MARK: - CodingKeys
    
    enum CodingKeys: String, CodingKey {
        case email, domain, valid, disposable
        case scamDomain = "scam_domain"
        case mxExists = "mx_exists"
        case mxRecords = "mx_records"
        case blacklistedMx = "blacklisted_mx"
        case freeEmail = "free_email"
        case didYouMean = "did_you_mean"
        case riskScore = "risk_score"
        case riskFactors = "risk_factors"
        case reason
        case emailProvider = "email_provider"
        case deliverabilityScore = "deliverability_score"
        case spf, dmarc
        case normalizedEmail = "normalized_email"
        case isAliased = "is_aliased"
        case aliasType = "alias_type"
    }
    
    // MARK: - Custom Decoding
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        
        email = try container.decode(String.self, forKey: .email)
        domain = try container.decode(String.self, forKey: .domain)
        valid = try container.decode(Bool.self, forKey: .valid)
        disposable = try container.decode(Bool.self, forKey: .disposable)
        scamDomain = try container.decode(Bool.self, forKey: .scamDomain)
        mxExists = try container.decode(Bool.self, forKey: .mxExists)
        mxRecords = try container.decodeIfPresent([MxRecord].self, forKey: .mxRecords) ?? []
        blacklistedMx = try container.decode(Bool.self, forKey: .blacklistedMx)
        freeEmail = try container.decode(Bool.self, forKey: .freeEmail)
        didYouMean = try container.decodeIfPresent(String.self, forKey: .didYouMean)
        
        // Decode risk score with fallback
        if let riskString = try container.decodeIfPresent(String.self, forKey: .riskScore) {
            riskScore = RiskScore(rawValue: riskString) ?? .low
        } else {
            riskScore = .low
        }
        
        riskFactors = try container.decodeIfPresent([String].self, forKey: .riskFactors) ?? []
        reason = try container.decodeIfPresent(String.self, forKey: .reason)
        emailProvider = try container.decodeIfPresent(String.self, forKey: .emailProvider)
        deliverabilityScore = try container.decodeIfPresent(Int.self, forKey: .deliverabilityScore) ?? 0
        spf = try container.decodeIfPresent(String.self, forKey: .spf) ?? "none"
        dmarc = try container.decodeIfPresent(String.self, forKey: .dmarc) ?? "none"
        normalizedEmail = try container.decodeIfPresent(String.self, forKey: .normalizedEmail) ?? email
        isAliased = try container.decodeIfPresent(Bool.self, forKey: .isAliased) ?? false
        aliasType = try container.decodeIfPresent(String.self, forKey: .aliasType)
    }
}

// MARK: - ValidationResult Extensions

public extension ValidationResult {
    /// Returns true if the email is valid and not high risk
    var isSafe: Bool {
        return valid && !isHighRisk
    }
    
    /// Returns true if the email has high or critical risk
    var isHighRisk: Bool {
        return riskScore == .high || riskScore == .critical
    }
    
    /// Returns true if the deliverability score meets the threshold (default 50)
    func isDeliverable(threshold: Int = 50) -> Bool {
        return deliverabilityScore >= threshold
    }
    
    /// Returns true if both SPF and DMARC pass
    var hasValidAuth: Bool {
        return spf == "pass" && dmarc == "pass"
    }
    
    /// Returns a user-friendly status description
    var statusDescription: String {
        if isSafe {
            return "Safe"
        } else if valid && isHighRisk {
            return "Risky"
        } else {
            return "Invalid"
        }
    }
}

// MARK: - RiskScore

/// Email risk assessment levels
public enum RiskScore: String, Codable, CaseIterable {
    case low = "low"
    case medium = "medium" 
    case high = "high"
    case critical = "critical"
    
    /// User-friendly description of the risk level
    public var description: String {
        switch self {
        case .low:
            return "Low Risk"
        case .medium:
            return "Medium Risk"
        case .high:
            return "High Risk"
        case .critical:
            return "Critical Risk"
        }
    }
    
    /// Color representation for UI display
    public var colorName: String {
        switch self {
        case .low:
            return "green"
        case .medium:
            return "yellow"
        case .high:
            return "orange"
        case .critical:
            return "red"
        }
    }
}

// MARK: - BulkValidationResult

/// Represents the result of bulk email validation
public struct BulkValidationResult: Codable, Equatable {
    /// Total number of emails validated
    public let total: Int
    
    /// Number of valid emails
    public let valid: Int
    
    /// Number of invalid emails
    public let invalid: Int
    
    /// Number of disposable emails
    public let disposable: Int
    
    /// Individual validation results
    public let results: [ValidationResult]
    
    public init(total: Int, valid: Int, invalid: Int, disposable: Int, results: [ValidationResult]) {
        self.total = total
        self.valid = valid
        self.invalid = invalid
        self.disposable = disposable
        self.results = results
    }
}

// MARK: - BulkValidationResult Extensions

public extension BulkValidationResult {
    /// Percentage of valid emails
    var validPercentage: Double {
        guard total > 0 else { return 0.0 }
        return Double(valid) / Double(total) * 100.0
    }
    
    /// Percentage of invalid emails
    var invalidPercentage: Double {
        guard total > 0 else { return 0.0 }
        return Double(invalid) / Double(total) * 100.0
    }
    
    /// Percentage of disposable emails
    var disposablePercentage: Double {
        guard total > 0 else { return 0.0 }
        return Double(disposable) / Double(total) * 100.0
    }
    
    /// Filter results to only valid emails
    var validEmails: [ValidationResult] {
        return results.filter { $0.valid }
    }
    
    /// Filter results to only invalid emails
    var invalidEmails: [ValidationResult] {
        return results.filter { !$0.valid }
    }
    
    /// Filter results to only disposable emails
    var disposableEmails: [ValidationResult] {
        return results.filter { $0.disposable }
    }
    
    /// Filter results to only safe emails (valid and low risk)
    var safeEmails: [ValidationResult] {
        return results.filter { $0.isSafe }
    }
    
    /// Filter results to only high risk emails
    var highRiskEmails: [ValidationResult] {
        return results.filter { $0.isHighRisk }
    }
}

// MARK: - UsageInfo

/// Represents API usage information
public struct UsageInfo: Codable, Equatable {
    /// Current plan name
    public let plan: String
    
    /// Number of API calls used
    public let used: Int
    
    /// API call limit for current plan
    public let limit: Int
    
    /// Remaining API calls
    public let remaining: Int
    
    /// When the quota resets (ISO 8601 format)
    public let resetDate: String
    
    // MARK: - CodingKeys
    
    enum CodingKeys: String, CodingKey {
        case plan, used, limit, remaining
        case resetDate = "reset_date"
    }
    
    public init(plan: String, used: Int, limit: Int, remaining: Int, resetDate: String) {
        self.plan = plan
        self.used = used
        self.limit = limit
        self.remaining = remaining
        self.resetDate = resetDate
    }
}

// MARK: - UsageInfo Extensions

public extension UsageInfo {
    /// Percentage of quota used
    var percentageUsed: Double {
        guard limit > 0 else { return 0.0 }
        return Double(used) / Double(limit) * 100.0
    }
    
    /// Whether quota is nearly exhausted (default threshold: 90%)
    func isQuotaNearlyExhausted(threshold: Double = 90.0) -> Bool {
        return percentageUsed > threshold
    }
    
    /// Whether quota is completely exhausted
    var isQuotaExhausted: Bool {
        return remaining <= 0
    }
    
    /// Parse reset date as Date
    var resetDateTime: Date? {
        let formatter = ISO8601DateFormatter()
        return formatter.date(from: resetDate)
    }
    
    /// Days until quota resets
    var daysUntilReset: Int? {
        guard let resetTime = resetDateTime else { return nil }
        let calendar = Calendar.current
        let now = Date()
        let components = calendar.dateComponents([.day], from: now, to: resetTime)
        return components.day
    }
    
    /// Usage status description
    var usageStatus: UsageStatus {
        if isQuotaExhausted {
            return .exhausted
        } else if isQuotaNearlyExhausted() {
            return .nearlyExhausted
        } else if percentageUsed > 50 {
            return .moderate
        } else {
            return .light
        }
    }
}

// MARK: - UsageStatus

/// Usage status levels
public enum UsageStatus: String, CaseIterable {
    case light = "light"
    case moderate = "moderate"
    case nearlyExhausted = "nearly_exhausted"
    case exhausted = "exhausted"
    
    /// User-friendly description
    public var description: String {
        switch self {
        case .light:
            return "Light Usage"
        case .moderate:
            return "Moderate Usage"
        case .nearlyExhausted:
            return "Nearly Exhausted"
        case .exhausted:
            return "Quota Exhausted"
        }
    }
    
    /// Color representation for UI
    public var colorName: String {
        switch self {
        case .light:
            return "green"
        case .moderate:
            return "yellow"
        case .nearlyExhausted:
            return "orange"
        case .exhausted:
            return "red"
        }
    }
}