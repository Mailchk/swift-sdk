import XCTest
@testable import Mailchk

final class ModelsTests: XCTestCase {
    
    // MARK: - ValidationResult Tests
    
    func testValidationResult_IsSafe_WithValidLowRisk_ReturnsTrue() {
        let result = createValidationResult(valid: true, riskScore: .low)
        XCTAssertTrue(result.isSafe)
    }
    
    func testValidationResult_IsSafe_WithValidHighRisk_ReturnsFalse() {
        let result = createValidationResult(valid: true, riskScore: .high)
        XCTAssertFalse(result.isSafe)
    }
    
    func testValidationResult_IsSafe_WithInvalidLowRisk_ReturnsFalse() {
        let result = createValidationResult(valid: false, riskScore: .low)
        XCTAssertFalse(result.isSafe)
    }
    
    func testValidationResult_IsHighRisk_WithHighRisk_ReturnsTrue() {
        let result = createValidationResult(valid: true, riskScore: .high)
        XCTAssertTrue(result.isHighRisk)
    }
    
    func testValidationResult_IsHighRisk_WithCriticalRisk_ReturnsTrue() {
        let result = createValidationResult(valid: true, riskScore: .critical)
        XCTAssertTrue(result.isHighRisk)
    }
    
    func testValidationResult_IsHighRisk_WithLowRisk_ReturnsFalse() {
        let result = createValidationResult(valid: true, riskScore: .low)
        XCTAssertFalse(result.isHighRisk)
    }
    
    func testValidationResult_IsDeliverable_WithDefaultThreshold() {
        let goodResult = createValidationResult(valid: true, riskScore: .low, deliverabilityScore: 75)
        let poorResult = createValidationResult(valid: true, riskScore: .low, deliverabilityScore: 25)
        
        XCTAssertTrue(goodResult.isDeliverable())
        XCTAssertFalse(poorResult.isDeliverable())
    }
    
    func testValidationResult_IsDeliverable_WithCustomThreshold() {
        let result = createValidationResult(valid: true, riskScore: .low, deliverabilityScore: 75)
        
        XCTAssertTrue(result.isDeliverable(threshold: 70))
        XCTAssertFalse(result.isDeliverable(threshold: 80))
    }
    
    func testValidationResult_HasValidAuth_WithBothPass() {
        let result = createValidationResult(valid: true, riskScore: .low, spf: "pass", dmarc: "pass")
        XCTAssertTrue(result.hasValidAuth)
    }
    
    func testValidationResult_HasValidAuth_WithOneFail() {
        let result1 = createValidationResult(valid: true, riskScore: .low, spf: "fail", dmarc: "pass")
        let result2 = createValidationResult(valid: true, riskScore: .low, spf: "pass", dmarc: "fail")
        
        XCTAssertFalse(result1.hasValidAuth)
        XCTAssertFalse(result2.hasValidAuth)
    }
    
    func testValidationResult_StatusDescription() {
        let safeResult = createValidationResult(valid: true, riskScore: .low)
        let riskyResult = createValidationResult(valid: true, riskScore: .high)
        let invalidResult = createValidationResult(valid: false, riskScore: .low)
        
        XCTAssertEqual(safeResult.statusDescription, "Safe")
        XCTAssertEqual(riskyResult.statusDescription, "Risky")
        XCTAssertEqual(invalidResult.statusDescription, "Invalid")
    }
    
    // MARK: - RiskScore Tests
    
    func testRiskScore_Description() {
        XCTAssertEqual(RiskScore.low.description, "Low Risk")
        XCTAssertEqual(RiskScore.medium.description, "Medium Risk")
        XCTAssertEqual(RiskScore.high.description, "High Risk")
        XCTAssertEqual(RiskScore.critical.description, "Critical Risk")
    }
    
    func testRiskScore_ColorName() {
        XCTAssertEqual(RiskScore.low.colorName, "green")
        XCTAssertEqual(RiskScore.medium.colorName, "yellow")
        XCTAssertEqual(RiskScore.high.colorName, "orange")
        XCTAssertEqual(RiskScore.critical.colorName, "red")
    }
    
    // MARK: - BulkValidationResult Tests
    
    func testBulkValidationResult_Percentages() {
        let result = BulkValidationResult(
            total: 100,
            valid: 75,
            invalid: 25,
            disposable: 10,
            results: []
        )
        
        XCTAssertEqual(result.validPercentage, 75.0, accuracy: 0.01)
        XCTAssertEqual(result.invalidPercentage, 25.0, accuracy: 0.01)
        XCTAssertEqual(result.disposablePercentage, 10.0, accuracy: 0.01)
    }
    
    func testBulkValidationResult_Percentages_WithZeroTotal() {
        let result = BulkValidationResult(
            total: 0,
            valid: 0,
            invalid: 0,
            disposable: 0,
            results: []
        )
        
        XCTAssertEqual(result.validPercentage, 0.0)
        XCTAssertEqual(result.invalidPercentage, 0.0)
        XCTAssertEqual(result.disposablePercentage, 0.0)
    }
    
    func testBulkValidationResult_FilterMethods() {
        let results = [
            createValidationResult(email: "safe@example.com", valid: true, riskScore: .low, disposable: false),
            createValidationResult(email: "risky@example.com", valid: true, riskScore: .high, disposable: false),
            createValidationResult(email: "invalid@example.com", valid: false, riskScore: .low, disposable: false),
            createValidationResult(email: "disposable@temp.com", valid: true, riskScore: .medium, disposable: true)
        ]
        
        let bulkResult = BulkValidationResult(
            total: 4,
            valid: 3,
            invalid: 1,
            disposable: 1,
            results: results
        )
        
        XCTAssertEqual(bulkResult.validEmails.count, 3)
        XCTAssertEqual(bulkResult.invalidEmails.count, 1)
        XCTAssertEqual(bulkResult.safeEmails.count, 1)
        XCTAssertEqual(bulkResult.highRiskEmails.count, 1)
        XCTAssertEqual(bulkResult.disposableEmails.count, 1)
        
        XCTAssertEqual(bulkResult.safeEmails.first?.email, "safe@example.com")
        XCTAssertEqual(bulkResult.highRiskEmails.first?.email, "risky@example.com")
        XCTAssertEqual(bulkResult.invalidEmails.first?.email, "invalid@example.com")
        XCTAssertEqual(bulkResult.disposableEmails.first?.email, "disposable@temp.com")
    }
    
    // MARK: - UsageInfo Tests
    
    func testUsageInfo_PercentageUsed() {
        let usage = UsageInfo(plan: "pro", used: 750, limit: 1000, remaining: 250, resetDate: "2024-12-01T10:30:00")
        XCTAssertEqual(usage.percentageUsed, 75.0, accuracy: 0.01)
    }
    
    func testUsageInfo_PercentageUsed_WithZeroLimit() {
        let usage = UsageInfo(plan: "free", used: 100, limit: 0, remaining: 0, resetDate: "2024-12-01T10:30:00")
        XCTAssertEqual(usage.percentageUsed, 0.0)
    }
    
    func testUsageInfo_IsQuotaNearlyExhausted() {
        let belowThreshold = UsageInfo(plan: "pro", used: 850, limit: 1000, remaining: 150, resetDate: "2024-12-01T10:30:00")
        let aboveThreshold = UsageInfo(plan: "pro", used: 920, limit: 1000, remaining: 80, resetDate: "2024-12-01T10:30:00")
        
        XCTAssertFalse(belowThreshold.isQuotaNearlyExhausted())
        XCTAssertTrue(aboveThreshold.isQuotaNearlyExhausted())
    }
    
    func testUsageInfo_IsQuotaNearlyExhausted_WithCustomThreshold() {
        let usage = UsageInfo(plan: "pro", used: 800, limit: 1000, remaining: 200, resetDate: "2024-12-01T10:30:00")
        
        XCTAssertFalse(usage.isQuotaNearlyExhausted(threshold: 85.0))
        XCTAssertTrue(usage.isQuotaNearlyExhausted(threshold: 75.0))
    }
    
    func testUsageInfo_IsQuotaExhausted() {
        let available = UsageInfo(plan: "pro", used: 900, limit: 1000, remaining: 100, resetDate: "2024-12-01T10:30:00")
        let exhausted = UsageInfo(plan: "pro", used: 1000, limit: 1000, remaining: 0, resetDate: "2024-12-01T10:30:00")
        let overExhausted = UsageInfo(plan: "pro", used: 1100, limit: 1000, remaining: -100, resetDate: "2024-12-01T10:30:00")
        
        XCTAssertFalse(available.isQuotaExhausted)
        XCTAssertTrue(exhausted.isQuotaExhausted)
        XCTAssertTrue(overExhausted.isQuotaExhausted)
    }
    
    func testUsageInfo_ResetDateTime() {
        let validDate = UsageInfo(plan: "pro", used: 500, limit: 1000, remaining: 500, resetDate: "2024-12-01T10:30:00")
        let invalidDate = UsageInfo(plan: "pro", used: 500, limit: 1000, remaining: 500, resetDate: "invalid-date")
        
        XCTAssertNotNil(validDate.resetDateTime)
        XCTAssertNil(invalidDate.resetDateTime)
        
        if let date = validDate.resetDateTime {
            let calendar = Calendar.current
            let components = calendar.dateComponents([.year, .month, .day, .hour, .minute], from: date)
            XCTAssertEqual(components.year, 2024)
            XCTAssertEqual(components.month, 12)
            XCTAssertEqual(components.day, 1)
            XCTAssertEqual(components.hour, 10)
            XCTAssertEqual(components.minute, 30)
        }
    }
    
    func testUsageInfo_UsageStatus() {
        let light = UsageInfo(plan: "pro", used: 200, limit: 1000, remaining: 800, resetDate: "2024-12-01T10:30:00")
        let moderate = UsageInfo(plan: "pro", used: 600, limit: 1000, remaining: 400, resetDate: "2024-12-01T10:30:00")
        let nearlyExhausted = UsageInfo(plan: "pro", used: 920, limit: 1000, remaining: 80, resetDate: "2024-12-01T10:30:00")
        let exhausted = UsageInfo(plan: "pro", used: 1000, limit: 1000, remaining: 0, resetDate: "2024-12-01T10:30:00")
        
        XCTAssertEqual(light.usageStatus, .light)
        XCTAssertEqual(moderate.usageStatus, .moderate)
        XCTAssertEqual(nearlyExhausted.usageStatus, .nearlyExhausted)
        XCTAssertEqual(exhausted.usageStatus, .exhausted)
    }
    
    // MARK: - UsageStatus Tests
    
    func testUsageStatus_Description() {
        XCTAssertEqual(UsageStatus.light.description, "Light Usage")
        XCTAssertEqual(UsageStatus.moderate.description, "Moderate Usage")
        XCTAssertEqual(UsageStatus.nearlyExhausted.description, "Nearly Exhausted")
        XCTAssertEqual(UsageStatus.exhausted.description, "Quota Exhausted")
    }
    
    func testUsageStatus_ColorName() {
        XCTAssertEqual(UsageStatus.light.colorName, "green")
        XCTAssertEqual(UsageStatus.moderate.colorName, "yellow")
        XCTAssertEqual(UsageStatus.nearlyExhausted.colorName, "orange")
        XCTAssertEqual(UsageStatus.exhausted.colorName, "red")
    }
    
    // MARK: - MxRecord Tests
    
    func testMxRecord_Equatable() {
        let record1 = MxRecord(exchange: "mail.example.com", priority: 10)
        let record2 = MxRecord(exchange: "mail.example.com", priority: 10)
        let record3 = MxRecord(exchange: "mail.example.com", priority: 20)
        let record4 = MxRecord(exchange: "mail2.example.com", priority: 10)
        
        XCTAssertEqual(record1, record2)
        XCTAssertNotEqual(record1, record3)
        XCTAssertNotEqual(record1, record4)
    }
    
    func testMxRecord_Hashable() {
        let record1 = MxRecord(exchange: "mail.example.com", priority: 10)
        let record2 = MxRecord(exchange: "mail.example.com", priority: 10)
        
        XCTAssertEqual(record1.hashValue, record2.hashValue)
        
        let set: Set<MxRecord> = [record1, record2]
        XCTAssertEqual(set.count, 1) // Should deduplicate
    }
    
    // MARK: - Helper Methods
    
    private func createValidationResult(
        email: String = "test@example.com",
        domain: String = "example.com",
        valid: Bool = true,
        riskScore: RiskScore = .low,
        disposable: Bool = false,
        deliverabilityScore: Int = 85,
        spf: String = "none",
        dmarc: String = "none"
    ) -> ValidationResult {
        return ValidationResult(
            email: email,
            domain: domain,
            valid: valid,
            disposable: disposable,
            scamDomain: false,
            mxExists: true,
            mxRecords: [],
            blacklistedMx: false,
            freeEmail: false,
            didYouMean: nil,
            riskScore: riskScore,
            riskFactors: [],
            reason: nil,
            emailProvider: nil,
            deliverabilityScore: deliverabilityScore,
            spf: spf,
            dmarc: dmarc,
            normalizedEmail: email,
            isAliased: false,
            aliasType: nil
        )
    }
}