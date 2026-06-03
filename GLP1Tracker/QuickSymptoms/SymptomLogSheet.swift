import SwiftUI
import SwiftData

/// Sheet for logging a single symptom immediately, without the full check-in questionnaire.
///
/// Shows the symptom name and any warning label, a toggle for "experiencing now",
/// an optional severity picker (1–5), and a primary "Log Symptom" button.
/// Calls the parent-provided `onLogged` closure on success so the parent can
/// show a confirmation toast and dismiss this sheet.
struct SymptomLogSheet: View {

    // MARK: - Inputs

    let symptom: Symptom
    /// Called after the entry is successfully persisted.
    let onLogged: () -> Void

    // MARK: - Environment

    @Environment(\.modelContext) private var modelContext
    @Environment(\.dismiss) private var dismiss

    // MARK: - State

    @State private var isPresent: Bool = true
    @State private var severity: Int = 3
    @State private var isSaving: Bool = false

    // MARK: - Body

    var body: some View {
        NavigationStack {
            Form {
                symptomHeaderSection
                presentToggleSection
                if isPresent && symptom.tracksSeverity {
                    severitySection
                }
            }
            .navigationTitle("Log Symptom")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { cancelButton }
            .safeAreaInset(edge: .bottom) {
                logButton
                    .padding()
            }
        }
    }

    // MARK: - Sections

    private var symptomHeaderSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 8) {
                Text(symptom.name)
                    .font(.title2.weight(.semibold))
                warningLabel
            }
            .padding(.vertical, 4)
        }
    }

    @ViewBuilder
    private var warningLabel: some View {
        switch symptom.warningLevel {
        case .stopDrug:
            Label("Speak to your doctor immediately if severe", systemImage: "exclamationmark.triangle.fill")
                .font(.caption)
                .foregroundStyle(.red)
        case .consultDoctor:
            Label("Mention this at your next appointment", systemImage: "info.circle.fill")
                .font(.caption)
                .foregroundStyle(.orange)
        case .normal:
            EmptyView()
        }
    }

    private var presentToggleSection: some View {
        Section {
            Toggle("Experiencing this now", isOn: $isPresent)
        } footer: {
            Text("Turn off to record that this symptom has resolved.")
                .font(.caption)
        }
    }

    private var severitySection: some View {
        Section("How bad is it?") {
            HStack(spacing: 10) {
                ForEach(1...5, id: \.self) { level in
                    severityButton(level: level)
                }
            }
            .padding(.vertical, 4)

            HStack {
                Text("Mild").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Text("Severe").font(.caption).foregroundStyle(.secondary)
            }
        }
    }

    private func severityButton(level: Int) -> some View {
        Button {
            severity = level
        } label: {
            VStack(spacing: 6) {
                Text(severityEmoji(level))
                    .font(.title2)
                Text("\(level)")
                    .font(.caption.bold())
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 12)
            .background(
                severity == level
                    ? accentColor.opacity(0.15)
                    : Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 12)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .strokeBorder(
                        severity == level ? accentColor.opacity(0.5) : Color.clear,
                        lineWidth: 1.5
                    )
            )
            .foregroundStyle(severity == level ? accentColor : .secondary)
            .animation(.spring(duration: 0.2), value: severity)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Toolbar / bottom bar

    private var cancelButton: some ToolbarContent {
        ToolbarItem(placement: .cancellationAction) {
            Button("Cancel") { dismiss() }
        }
    }

    private var logButton: some View {
        Button {
            Task { await saveEntry() }
        } label: {
            Group {
                if isSaving {
                    ProgressView()
                } else {
                    Text("Log Symptom")
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .buttonStyle(.borderedProminent)
        .tint(accentColor)
        .controlSize(.large)
        .disabled(isSaving)
    }

    // MARK: - Save

    private func saveEntry() async {
        isSaving = true
        await QuickSymptomLogger.log(
            symptom: symptom,
            present: isPresent,
            severity: isPresent && symptom.tracksSeverity ? severity : nil,
            modelContext: modelContext
        )
        isSaving = false
        onLogged()
        dismiss()
    }

    // MARK: - Helpers

    private var accentColor: Color {
        switch symptom.warningLevel {
        case .stopDrug:      return .red
        case .consultDoctor: return .orange
        case .normal:        return .accentColor
        }
    }

    private func severityEmoji(_ level: Int) -> String {
        switch level {
        case 1: return "😌"
        case 2: return "😕"
        case 3: return "😣"
        case 4: return "😖"
        default: return "😫"
        }
    }
}
