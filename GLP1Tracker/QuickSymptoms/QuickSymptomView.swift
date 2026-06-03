import SwiftUI

/// Main tab view for logging a single symptom at any time, outside the full check-in flow.
///
/// Symptoms are grouped by category in a `List`. Tapping a row opens `SymptomLogSheet`
/// as a modal sheet. A brief toast confirmation appears after a successful log.
struct QuickSymptomView: View {

    // MARK: - State

    @State private var selectedSymptom: Symptom?
    @State private var showToast: Bool = false
    @State private var toastSymptomName: String = ""

    // MARK: - Body

    var body: some View {
        NavigationStack {
            List {
                ForEach(SymptomCategory.allCases, id: \.self) { category in
                    let symptomsInCategory = SymptomList.all.filter { $0.category == category }
                    if !symptomsInCategory.isEmpty {
                        Section(categoryTitle(category)) {
                            ForEach(symptomsInCategory) { symptom in
                                symptomRow(symptom)
                            }
                        }
                    }
                }
            }
            .navigationTitle("Log a Symptom")
            .sheet(item: $selectedSymptom) { symptom in
                SymptomLogSheet(symptom: symptom) {
                    toastSymptomName = symptom.name
                    showToast = true
                }
            }
            .overlay(alignment: .bottom) {
                if showToast {
                    toastBanner
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                        .padding(.bottom, 16)
                }
            }
            .animation(.easeInOut(duration: 0.3), value: showToast)
            .onChange(of: showToast) { _, isShowing in
                if isShowing {
                    dismissToastAfterDelay()
                }
            }
        }
    }

    // MARK: - Row

    private func symptomRow(_ symptom: Symptom) -> some View {
        Button {
            selectedSymptom = symptom
        } label: {
            HStack {
                Text(symptom.name)
                    .foregroundStyle(.primary)
                Spacer()
                warningBadge(symptom.warningLevel)
            }
        }
    }

    // MARK: - Warning badge

    @ViewBuilder
    private func warningBadge(_ level: WarningLevel) -> some View {
        switch level {
        case .stopDrug:
            Text("!!")
                .font(.caption.bold())
                .foregroundStyle(.white)
                .padding(.horizontal, 6)
                .padding(.vertical, 3)
                .background(.red, in: Capsule())
        case .consultDoctor:
            Text("!")
                .font(.caption.bold())
                .foregroundStyle(.white)
                .padding(.horizontal, 7)
                .padding(.vertical, 3)
                .background(.orange, in: Capsule())
        case .normal:
            EmptyView()
        }
    }

    // MARK: - Toast

    private var toastBanner: some View {
        HStack(spacing: 8) {
            Image(systemName: "checkmark.circle.fill")
                .foregroundStyle(.green)
            Text("\(toastSymptomName) logged")
                .font(.subheadline.weight(.medium))
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 12)
        .background(.regularMaterial, in: Capsule())
        .shadow(radius: 4)
    }

    private func dismissToastAfterDelay() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 2.5) {
            showToast = false
        }
    }

    // MARK: - Helpers

    private func categoryTitle(_ category: SymptomCategory) -> String {
        switch category {
        case .common:      return "Common"
        case .lessCommon:  return "Less Common"
        case .rare:        return "Rare / Severe"
        case .situational: return "Situational"
        }
    }
}
