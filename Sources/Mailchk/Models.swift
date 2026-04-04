import Foundation

// MARK: - MxRecord

/// An MX record for a domain.
public struct MxRecord: Codable, Equatable, Hashable {
    /// Mail exchange server hostname.
    public let exchange: String
    /// Priority value (lower = higher priority).
    public let priority: Int

    public init(exchange: String, priority: Int) {
        self.exchange = exchange
        self.priority = priority
    }
}

// MARK: - ValidationResult

/// The result of validating a single email address.
public struct ValidationResult: Codable, Equatable {
    public let email: String
    public let domain: String
    public let valid: Bool
    public let disposable: Bool
    public let scamDomain: Bool
    public let mxExists: Bool
    /// MX records for the domain. Absent or null in the API response is treated as an empty list.
    public let mxRecords: [MxRecord]
    public let blacklistedMx: Bool
    public let freeEmail: Bool
    /// Suggested correction for misspelled domains.
    public let didYouMean: String?
    /// Risk level: low, medium, high, or critical.
    public let riskScore: RiskScore
    public let riskFactors: [String]
    public let reason: String?
    public let emailProvider: String?
    /// Deliverability score from 0–100.
    public let deliverabilityScore: Int
    /// SPF record status: "pass", "fail", or "none".
    public let spf: String
    /// DMARC record status: "pass", "fail", or "none".
    public let dmarc: String
    public let normalizedEmail: String
    public let isAliased: Bool
    /// Alias type: "plus_addressing", "dot_variation", "subdomain_addressing", "provider_alias", or nil.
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
        let c = try decoder.container(keyedBy: CodingKeys.self)

        email = try c.decode(String.self, forKey: .email)
        domain = try c.decode(String.self, forKey: .domain)
        valid = try c.decode(Bool.self, forKey: .valid)
        disposable = try c.decode(Bool.self, forKey: .disposable)
        scamDomain = try c.decode(Bool.self, forKey: .scamDomain)
        mxExists = try c.decode(Bool.self, forKey: .mxExists)
        // mx_records may be absent or null — treat as empty list
        mxRecords = try c.decodeIfPresent([MxRecord].self, forKey: .mxRecords) ?? []
        blacklistedMx = try c.decode(Bool.self, forKey: .blacklistedMx)
        freeEmail = try c.decode(Bool.self, forKey: .freeEmail)
        didYouMean = try c.decodeIfPresent(String.self, forKey: .didYouMean)
        riskScore = RiskScore(rawValue: try c.decodeIfPresent(String.self, forKey: .riskScore) ?? "") ?? .low
        riskFactors = try c.decodeIfPresent([String].self, forKey: .riskFactors) ?? []
        reason = try c.decodeIfPresent(String.self, forKey: .reason)
        emailProvider = try c.decodeIfPresent(String.self, forKey: .emailProvider)
        deliverabilityScore = try c.decodeIfPresent(Int.self, forKey: .deliverabilityScore) ?? 0
        spf = try c.decodeIfPresent(String.self, forKey: .spf) ?? "none"
        dmarc = try c.decodeIfPresent(String.self, forKey: .dmarc) ?? "none"
        normalizedEmail = try c.decodeIfPresent(String.self, forKey: .normalizedEmail) ?? email
        isAliased = try c.decodeIfPresent(Bool.self, forKey: .isAliased) ?? false
        aliasType = try c.decodeIfPresent(String.self, forKey: .aliasType)
    }

    // MARK: - Memberwise Init (for testing)

    public init(
        email: String,
        domain: String,
        valid: Bool,
        disposable: Bool,
        scamDomain: Bool,
        mxExists: Bool,
        mxRecords: [MxRecord],
        blacklistedMx: Bool,
        freeEmail: Bool,
        didYouMean: String?,
        riskScore: RiskScore,
        riskFactors: [String],
        reason: String?,
        emailProvider: String?,
        deliverabilityScore: Int,
        spf: String,
        dmarc: String,
        normalizedEmail: String,
        isAliased: Bool,
        aliasType: String?
    ) {
        self.email = email
        self.domain = domain
        self.valid = valid
        self.disposable = disposable
        self.scamDomain = scamDomain
        self.mxExists = mxExists
        self.mxRecords = mxRecords
        self.blacklistedMx = blacklistedMx
        self.freeEmail = freeEmail
        self.didYouMean = didYouMean
        self.riskScore = riskScore
        self.riskFactors = riskFactors
        self.reason = reason
        self.emailProvider = emailProvider
        self.deliverabilityScore = deliverabilityScore
        self.spf = spf
        self.dmarc = dmarc
        self.normalizedEmail = normalizedEmail
        self.isAliased = isAliased
        self.aliasType = aliasType
    }
}

// MARK: - ValidationResult Helpers

public extension ValidationResult {
    /// True if the email is valid and risk score is low or medium.
    var isSafe: Bool {
        valid && (riskScore == .low || riskScore == .medium)
    }

    /// True if risk score is high or critical.
    var isHighRisk: Bool {
        riskScore == .high || riskScore == .critical
    }

    /// True if deliverability score meets the given threshold (default 50).
    func isDeliverable(threshold: Int = 50) -> Bool {
        deliverabilityScore >= threshold
    }

    /// True if both SPF and DMARC are "pass".
    var hasValidAuth: Bool {
        spf == "pass" && dmarc == "pass"
    }

    /// User-friendly status string.
    var statusDescription: String {
        if isSafe { return "Safe" }
        if valid && isHighRisk { return "Risky" }
        return "Invalid"
    }
}

// MARK: - RiskScore

/// Email risk assessment levels.
public enum RiskScore: String, Codable, CaseIterable {
    case low = "low"
    case medium = "medium"
    case high = "high"
    case critical = "critical"

    public var description: String {
        switch self {
        case .low:      return "Low Risk"
        case .medium:   return "Medium Risk"
        case .high:     return "High Risk"
        case .critical: return "Critical Risk"
        }
    }

    public var colorName: String {
        switch self {
        case .low:      return "green"
        case .medium:   return "yellow"
        case .high:     return "orange"
        case .critical: return "red"
        }
    }
}

// MARK: - BulkValidationResult

/// The result of validating multiple email addresses.
///
/// Aggregate counts are computed client-side from the results list;
/// the API only returns `{"results": [...]}`.
public struct BulkValidationResult {
    /// Total number of emails validated.
    public let total: Int
    /// Number of valid emails.
    public let valid: Int
    /// Number of invalid emails.
    public let invalid: Int
    /// Number of disposable emails.
    public let disposable: Int
    /// Individual validation results.
    public let results: [ValidationResult]

    /// Build from a raw results list, computing counts automatically.
    public init(from results: [ValidationResult]) {
        self.results = results
        self.total = results.count
        self.valid = results.filter { $0.valid }.count
        self.invalid = results.filter { !$0.valid }.count
        self.disposable = results.filter { $0.disposable }.count
    }
}

// MARK: - BulkValidationResult Helpers

public extension BulkValidationResult {
    /// Percentage of valid emails (0.0–100.0).
    var validPercentage: Double {
        guard total > 0 else { return 0.0 }
        return Double(valid) / Double(total) * 100.0
    }

    /// Percentage of disposable emails (0.0–100.0).
    var disposablePercentage: Double {
        guard total > 0 else { return 0.0 }
        return Double(disposable) / Double(total) * 100.0
    }

    /// Percentage of invalid emails (0.0–100.0).
    var invalidPercentage: Double {
        guard total > 0 else { return 0.0 }
        return Double(invalid) / Double(total) * 100.0
    }

    var validEmails: [ValidationResult]      { results.filter { $0.valid } }
    var invalidEmails: [ValidationResult]    { results.filter { !$0.valid } }
    var disposableEmails: [ValidationResult] { results.filter { $0.disposable } }
    var safeEmails: [ValidationResult]       { results.filter { $0.isSafe } }
    var highRiskEmails: [ValidationResult]   { results.filter { $0.isHighRisk } }
}
