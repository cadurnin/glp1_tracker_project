import SwiftUI
import SwiftData

/// Groups symptom entries by calendar day and renders them in reverse-chronological order.
///
/// Each day is a section header; within each day entries are sorted earliest-to-latest
/// so the timeline reads top-to-bottom. Only entries where `present == true` are shown.
struct SymptomLogSection: View {

    @Query(sort: \SymptomEntry.date, order: .reverse) private var allEntries: [SymptomEntry]

    /// All present entries grouped by calendar day, most recent day first.
    private var groupedEntries: [(day: Date, entries: [SymptomEntry])] {
        let presentEntries = allEntries.filter { $0.present }
        let grouped = Dictionary(grouping: presentEntries) {
            Calendar.current.startOfDay(for: $0.date)
        }
        return grouped.keys
            .sorted(by: >)
            .map { day in (day: day, entries: grouped[day]!.sorted { $0.date < $1.date }) }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Symptom Log")
                .font(.headline)
                .padding(.horizontal)

            if groupedEntries.isEmpty {
                Text("No symptoms logged yet.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .padding(.horizontal)
            } else {
                ForEach(groupedEntries, id: \.day) { group in
                    daySection(day: group.day, entries: group.entries)
                }
            }
        }
    }

    private func daySection(day: Date, entries: [SymptomEntry]) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(day.formatted(date: .complete, time: .omitted))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.secondary)
                .padding(.horizontal)

            ForEach(entries, id: \.persistentModelID) { entry in
                SymptomLogRow(entry: entry)
            }
        }
    }
}

// MARK: - Row

/// Single row in the symptom log showing name, time, and optional severity.
struct SymptomLogRow: View {
    let entry: SymptomEntry

    private var symptomName: String {
        SymptomList.all.first { $0.id == entry.symptomId }?.name ?? entry.symptomId
    }

    private var warningLevel: WarningLevel {
        SymptomList.all.first { $0.id == entry.symptomId }?.warningLevel ?? .normal
    }

    var body: some View {
        HStack(spacing: 12) {
            Circle()
                .fill(dotColor)
                .frame(width: 8, height: 8)

            VStack(alignment: .leading, spacing: 2) {
                Text(symptomName)
                    .font(.subheadline.weight(.medium))
                if let severity = entry.severity {
                    Text("Severity \(severity)/5")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }

            Spacer()

            Text(entry.date.formatted(date: .omitted, time: .shortened))
                .font(.caption)
                .foregroundStyle(.tertiary)
        }
        .padding(.horizontal)
        .padding(.vertical, 6)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 10))
        .padding(.horizontal)
    }

    private var dotColor: Color {
        switch warningLevel {
        case .stopDrug:      return .red
        case .consultDoctor: return .orange
        case .normal:        return .accentColor
        }
    }
}
