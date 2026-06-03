import Foundation
import HealthKit
import SwiftData

// MARK: - Pure logic

enum QuickSymptomLogger {

    /// Constructs a standalone `SymptomEntry` for a single symptom without any side effects.
    ///
    /// Severity is included only when the symptom tracks severity **and** the symptom is
    /// present. When `present` is false, severity is always `nil` regardless of what is passed.
    ///
    /// The returned entry has no parent `DailyCheckIn` — `checkInId` is a new UUID used only
    /// as a unique row identifier.
    ///
    /// - Parameters:
    ///   - symptom: The symptom being logged.
    ///   - present: Whether the user is currently experiencing the symptom.
    ///   - severity: Severity level 1–5. Ignored when `present` is false or `symptom.tracksSeverity` is false.
    ///   - date: Timestamp for the entry.
    /// - Returns: A fully initialised `SymptomEntry`.
    static func buildEntry(
        symptom: Symptom,
        present: Bool,
        severity: Int?,
        date: Date
    ) -> SymptomEntry {
        let effectiveSeverity = present && symptom.tracksSeverity ? severity : nil
        return SymptomEntry(
            symptomId: symptom.id,
            present: present,
            severity: effectiveSeverity,
            date: date,
            checkInId: UUID()
        )
    }

    // MARK: - Orchestrator

    /// Inserts a standalone `SymptomEntry` into the store and writes to HealthKit if applicable.
    ///
    /// The entry is stored independently — no `DailyCheckIn` is created or modified, so the
    /// full check-in wizard is never blocked.
    /// HealthKit writes are skipped when `HKHealthStore.isHealthDataAvailable()` returns false.
    ///
    /// - Parameters:
    ///   - symptom: The symptom to log.
    ///   - present: Whether the user is experiencing the symptom.
    ///   - severity: Severity level 1–5, or `nil`.
    ///   - modelContext: The SwiftData `ModelContext` to insert the record into.
    @MainActor
    static func log(
        symptom: Symptom,
        present: Bool,
        severity: Int?,
        modelContext: ModelContext
    ) async {
        let date = Date()
        let entry = buildEntry(symptom: symptom, present: present, severity: severity, date: date)
        modelContext.insert(entry)
        try? modelContext.save()

        if present, let healthKitTypeId = symptom.healthKitTypeId {
            await writeToHealthKit(symptomId: symptom.id, healthKitTypeId: healthKitTypeId, date: date)
        }
    }

    // MARK: - Private helpers

    /// Writes a single `HKCategorySample` for the symptom to HealthKit.
    ///
    /// Handles `appetite_decreased` specially using `HKCategoryValueAppetiteChanges.decreased`;
    /// all other symptoms use `HKCategoryValuePresence.present`.
    /// Silently returns when HealthKit is unavailable; logs errors to the console.
    ///
    /// - Parameters:
    ///   - symptomId: The internal symptom identifier used to select the correct HK value.
    ///   - healthKitTypeId: The raw `HKCategoryTypeIdentifier` string.
    ///   - date: The sample timestamp.
    private static func writeToHealthKit(
        symptomId: String,
        healthKitTypeId: String,
        date: Date
    ) async {
        guard HKHealthStore.isHealthDataAvailable() else { return }

        let categoryId = HKCategoryTypeIdentifier(rawValue: healthKitTypeId)
        let categoryType = HKCategoryType(categoryId)

        let value: Int = symptomId == "appetite_decreased"
            ? HKCategoryValueAppetiteChanges.decreased.rawValue
            : HKCategoryValuePresence.present.rawValue

        let sample = HKCategorySample(type: categoryType, value: value, start: date, end: date)

        do {
            try await HealthKitManager.shared.store.save(sample)
        } catch {
            print("[QuickSymptomLogger] HealthKit save failed for \(symptomId): \(error)")
        }
    }
}
