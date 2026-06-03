import XCTest
@testable import GLP1Tracker

final class QuickSymptomLoggerTests: XCTestCase {

    // MARK: - Fixtures

    /// A symptom that tracks severity (nausea, warningLevel .normal).
    private let nauseaSymptom = SymptomList.all.first { $0.id == "nausea" }!

    /// A symptom that does NOT track severity (appetite_decreased).
    private let appetiteSymptom = SymptomList.all.first { $0.id == "appetite_decreased" }!

    /// A symptom with a .stopDrug warning and no HealthKit mapping (pancreatitis).
    private let pancreatitisSymptom = SymptomList.all.first { $0.id == "pancreatitis" }!

    private let referenceDate = Date(timeIntervalSince1970: 1_700_000_000)
    private let referenceCheckInId = UUID()

    // MARK: - symptomId is preserved

    func test_buildEntry_stores_correct_symptomId() {
        let entry = QuickSymptomLogger.buildEntry(
            symptom: nauseaSymptom,
            present: true,
            severity: 2,
            date: referenceDate,
            checkInId: referenceCheckInId
        )
        XCTAssertEqual(entry.symptomId, "nausea")
    }

    // MARK: - present flag is preserved

    func test_buildEntry_present_true_is_stored() {
        let entry = QuickSymptomLogger.buildEntry(
            symptom: nauseaSymptom,
            present: true,
            severity: 1,
            date: referenceDate,
            checkInId: referenceCheckInId
        )
        XCTAssertTrue(entry.present)
    }

    func test_buildEntry_present_false_is_stored() {
        let entry = QuickSymptomLogger.buildEntry(
            symptom: nauseaSymptom,
            present: false,
            severity: nil,
            date: referenceDate,
            checkInId: referenceCheckInId
        )
        XCTAssertFalse(entry.present)
    }

    // MARK: - severity rules

    func test_buildEntry_severity_included_when_present_and_tracks_severity() {
        let entry = QuickSymptomLogger.buildEntry(
            symptom: nauseaSymptom,
            present: true,
            severity: 4,
            date: referenceDate,
            checkInId: referenceCheckInId
        )
        XCTAssertEqual(entry.severity, 4)
    }

    func test_buildEntry_severity_nil_when_present_is_false() {
        let entry = QuickSymptomLogger.buildEntry(
            symptom: nauseaSymptom,
            present: false,
            severity: 3,
            date: referenceDate,
            checkInId: referenceCheckInId
        )
        XCTAssertNil(entry.severity,
            "Severity must be nil when the symptom is not present, even if a value was passed.")
    }

    func test_buildEntry_severity_nil_when_symptom_does_not_track_severity() {
        let entry = QuickSymptomLogger.buildEntry(
            symptom: appetiteSymptom,
            present: true,
            severity: 5,
            date: referenceDate,
            checkInId: referenceCheckInId
        )
        XCTAssertNil(entry.severity,
            "Severity must be nil for symptoms where tracksSeverity is false.")
    }

    func test_buildEntry_severity_nil_when_not_present_and_does_not_track_severity() {
        let entry = QuickSymptomLogger.buildEntry(
            symptom: appetiteSymptom,
            present: false,
            severity: nil,
            date: referenceDate,
            checkInId: referenceCheckInId
        )
        XCTAssertNil(entry.severity)
    }

    func test_buildEntry_severity_nil_when_caller_passes_nil_and_present_and_tracks_severity() {
        let entry = QuickSymptomLogger.buildEntry(
            symptom: nauseaSymptom,
            present: true,
            severity: nil,
            date: referenceDate,
            checkInId: referenceCheckInId
        )
        XCTAssertNil(entry.severity,
            "When the caller explicitly passes nil severity the entry must store nil.")
    }

    // MARK: - date and checkInId are propagated

    func test_buildEntry_date_is_propagated() {
        let entry = QuickSymptomLogger.buildEntry(
            symptom: nauseaSymptom,
            present: true,
            severity: 1,
            date: referenceDate,
            checkInId: referenceCheckInId
        )
        XCTAssertEqual(entry.date, referenceDate)
    }

    func test_buildEntry_checkInId_is_propagated() {
        let entry = QuickSymptomLogger.buildEntry(
            symptom: nauseaSymptom,
            present: true,
            severity: 1,
            date: referenceDate,
            checkInId: referenceCheckInId
        )
        XCTAssertEqual(entry.checkInId, referenceCheckInId)
    }

    // MARK: - stop-drug symptom (no tracksSeverity by default, but warningLevel matters)

    func test_buildEntry_stop_drug_symptom_stores_correct_id() {
        let entry = QuickSymptomLogger.buildEntry(
            symptom: pancreatitisSymptom,
            present: true,
            severity: 2,
            date: referenceDate,
            checkInId: referenceCheckInId
        )
        XCTAssertEqual(entry.symptomId, "pancreatitis")
    }
}
