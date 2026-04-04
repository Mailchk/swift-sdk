import XCTest
@testable import Mailchk

final class ModelsTests: XCTestCase {

    // MARK: - ValidationResult Helpers

    func testIsSafe_ValidLowRisk_ReturnsTrue() {
        XCTAssertTrue(makeResult(valid: true, riskScore: .low).isSafe)
    }

    func testIsSafe_ValidMediumRisk_ReturnsTrue() {
        XCTAssertTrue(makeResult(valid: true, riskScore: .medium).isSafe)
    }

    func testIsSafe_ValidHighRisk_ReturnsFalse() {
        XCTAssertFalse(makeResult(valid: true, riskScore: .high).isSafe)
    }

    func testIsSafe_ValidCriticalRisk_ReturnsFalse() {
        XCTAssertFalse(makeResult(valid: true, riskScore: .critical).isSafe)
    }

    func testIsSafe_InvalidLowRisk_ReturnsFalse() {
        XCTAssertFalse(makeResult(valid: false, riskScore: .low).isSafe)
    }

    func testIsHighRisk_High_ReturnsTrue() {
        XCTAssertTrue(makeResult(valid: true, riskScore: .high).isHighRisk)
    }

    func testIsHighRisk_Critical_ReturnsTrue() {
        XCTAssertTrue(makeResult(valid: true, riskScore: .critical).isHighRisk)
    }

    func testIsHighRisk_Low_ReturnsFalse() {
        XCTAssertFalse(makeResult(valid: true, riskScore: .low).isHighRisk)
    }

    func testIsDeliverable_DefaultThreshold_50() {
        XCTAssertTrue(makeResult(deliverabilityScore: 50).isDeliverable())
        XCTAssertTrue(makeResult(deliverabilityScore: 75).isDeliverable())
        XCTAssertFalse(makeResult(deliverabilityScore: 49).isDeliverable())
    }

    func testIsDeliverable_CustomThreshold() {
        XCTAssertTrue(makeResult(deliverabilityScore: 80).isDeliverable(threshold: 80))
        XCTAssertFalse(makeResult(deliverabilityScore: 79).isDeliverable(threshold: 80))
    }

    func testHasValidAuth_BothPass_ReturnsTrue() {
        XCTAssertTrue(makeResult(spf: "pass", dmarc: "pass").hasValidAuth)
    }

    func testHasValidAuth_SpfFail_ReturnsFalse() {
        XCTAssertFalse(makeResult(spf: "fail", dmarc: "pass").hasValidAuth)
    }

    func testHasValidAuth_DmarcFail_ReturnsFalse() {
        XCTAssertFalse(makeResult(spf: "pass", dmarc: "fail").hasValidAuth)
    }

    func testHasValidAuth_BothNone_ReturnsFalse() {
        XCTAssertFalse(makeResult(spf: "none", dmarc: "none").hasValidAuth)
    }

    func testStatusDescription_Safe() {
        XCTAssertEqual(makeResult(valid: true, riskScore: .low).statusDescription, "Safe")
    }

    func testStatusDescription_Risky() {
        XCTAssertEqual(makeResult(valid: true, riskScore: .high).statusDescription, "Risky")
    }

    func testStatusDescription_Invalid() {
        XCTAssertEqual(makeResult(valid: false, riskScore: .low).statusDescription, "Invalid")
    }

    // MARK: - RiskScore

    func testRiskScore_RawValues() {
        XCTAssertEqual(RiskScore.low.rawValue, "low")
        XCTAssertEqual(RiskScore.medium.rawValue, "medium")
        XCTAssertEqual(RiskScore.high.rawValue, "high")
        XCTAssertEqual(RiskScore.critical.rawValue, "critical")
    }

    func testRiskScore_Descriptions() {
        XCTAssertEqual(RiskScore.low.description, "Low Risk")
        XCTAssertEqual(RiskScore.medium.description, "Medium Risk")
        XCTAssertEqual(RiskScore.high.description, "High Risk")
        XCTAssertEqual(RiskScore.critical.description, "Critical Risk")
    }

    func testRiskScore_ColorNames() {
        XCTAssertEqual(RiskScore.low.colorName, "green")
        XCTAssertEqual(RiskScore.medium.colorName, "yellow")
        XCTAssertEqual(RiskScore.high.colorName, "orange")
        XCTAssertEqual(RiskScore.critical.colorName, "red")
    }

    // MARK: - BulkValidationResult

    func testBulkValidationResult_ComputesCountsFromResults() {
        let results = [
            makeResult(email: "a@e.com", valid: true, disposable: false),
            makeResult(email: "b@e.com", valid: true, disposable: true),
            makeResult(email: "c@e.com", valid: false, disposable: false),
        ]
        let bulk = BulkValidationResult(from: results)
        XCTAssertEqual(bulk.total, 3)
        XCTAssertEqual(bulk.valid, 2)
        XCTAssertEqual(bulk.invalid, 1)
        XCTAssertEqual(bulk.disposable, 1)
    }

    func testBulkValidationResult_Percentages() {
        let results = [
            makeResult(valid: true, disposable: false),
            makeResult(valid: true, disposable: true),
            makeResult(valid: false, disposable: false),
            makeResult(valid: false, disposable: false),
        ]
        let bulk = BulkValidationResult(from: results)
        XCTAssertEqual(bulk.validPercentage, 50.0, accuracy: 0.01)
        XCTAssertEqual(bulk.disposablePercentage, 25.0, accuracy: 0.01)
        XCTAssertEqual(bulk.invalidPercentage, 50.0, accuracy: 0.01)
    }

    func testBulkValidationResult_Percentages_EmptyList() {
        let bulk = BulkValidationResult(from: [])
        XCTAssertEqual(bulk.validPercentage, 0.0)
        XCTAssertEqual(bulk.disposablePercentage, 0.0)
        XCTAssertEqual(bulk.invalidPercentage, 0.0)
    }

    func testBulkValidationResult_FilterHelpers() {
        let results = [
            makeResult(email: "safe@e.com", valid: true, riskScore: .low, disposable: false),
            makeResult(email: "risky@e.com", valid: true, riskScore: .high, disposable: false),
            makeResult(email: "inv@e.com", valid: false, riskScore: .low, disposable: false),
            makeResult(email: "disp@e.com", valid: true, riskScore: .medium, disposable: true),
        ]
        let bulk = BulkValidationResult(from: results)
        XCTAssertEqual(bulk.validEmails.count, 3)
        XCTAssertEqual(bulk.invalidEmails.count, 1)
        XCTAssertEqual(bulk.safeEmails.count, 2)   // low + medium risk, both valid
        XCTAssertEqual(bulk.highRiskEmails.count, 1)
        XCTAssertEqual(bulk.disposableEmails.count, 1)
    }

    // MARK: - MxRecord

    func testMxRecord_Equatable() {
        let r1 = MxRecord(exchange: "mail.example.com", priority: 10)
        let r2 = MxRecord(exchange: "mail.example.com", priority: 10)
        let r3 = MxRecord(exchange: "mail.example.com", priority: 20)
        XCTAssertEqual(r1, r2)
        XCTAssertNotEqual(r1, r3)
    }

    func testMxRecord_Hashable() {
        let r1 = MxRecord(exchange: "mail.example.com", priority: 10)
        let r2 = MxRecord(exchange: "mail.example.com", priority: 10)
        let set: Set<MxRecord> = [r1, r2]
        XCTAssertEqual(set.count, 1)
    }

    // MARK: - JSON Decoding

    func testValidationResult_Decoding_MxRecordsAbsent_DecodesAsEmptyList() throws {
        let json = """
        {
          "email": "a@b.com", "domain": "b.com", "valid": true, "disposable": false,
          "scam_domain": false, "mx_exists": false, "blacklisted_mx": false,
          "free_email": false, "risk_score": "low", "risk_factors": [],
          "deliverability_score": 50, "spf": "none", "dmarc": "none",
          "normalized_email": "a@b.com", "is_aliased": false
        }
        """.data(using: .utf8)!
        let result = try JSONDecoder().decode(ValidationResult.self, from: json)
        XCTAssertEqual(result.mxRecords, [])
    }

    func testValidationResult_Decoding_NullMxRecords_DecodesAsEmptyList() throws {
        let json = """
        {
          "email": "a@b.com", "domain": "b.com", "valid": true, "disposable": false,
          "scam_domain": false, "mx_exists": false, "mx_records": null,
          "blacklisted_mx": false, "free_email": false, "risk_score": "medium",
          "risk_factors": [], "deliverability_score": 50, "spf": "none", "dmarc": "none",
          "normalized_email": "a@b.com", "is_aliased": false
        }
        """.data(using: .utf8)!
        let result = try JSONDecoder().decode(ValidationResult.self, from: json)
        XCTAssertEqual(result.mxRecords, [])
    }

    func testValidationResult_Decoding_UnknownRiskScore_FallsBackToLow() throws {
        let json = """
        {
          "email": "a@b.com", "domain": "b.com", "valid": true, "disposable": false,
          "scam_domain": false, "mx_exists": true, "blacklisted_mx": false,
          "free_email": false, "risk_score": "unknown_value", "risk_factors": [],
          "deliverability_score": 80, "spf": "pass", "dmarc": "pass",
          "normalized_email": "a@b.com", "is_aliased": false
        }
        """.data(using: .utf8)!
        let result = try JSONDecoder().decode(ValidationResult.self, from: json)
        XCTAssertEqual(result.riskScore, .low)
    }

    // MARK: - Helpers

    private func makeResult(
        email: String = "test@example.com",
        domain: String = "example.com",
        valid: Bool = true,
        riskScore: RiskScore = .low,
        disposable: Bool = false,
        deliverabilityScore: Int = 80,
        spf: String = "none",
        dmarc: String = "none"
    ) -> ValidationResult {
        ValidationResult(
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
