import SwiftUI

struct RulesView: View {
    @Bindable var controller: RulesController

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                Text("Rules").font(.title2.bold()).accessibilityAddTraits(.isHeader)
                Text("Sample data — preview only").font(.headline)
                Text("No real notifications are loaded or changed. Keep newest N retains the most recent items. A cleanup candidate is a preview match, not a completed action.")
                HStack {
                    Button("Load Sample Items") { controller.load(SampleItems.items, reference: SampleItems.reference) }
                    Button("Preview") { controller.startPreview() }.disabled(!controller.canPreview)
                    Button("Reset") { controller.reset() }
                }
                if controller.isPaused { Text("Paused. Resume in General before previewing; resume does not run a preview.") }
                if controller.isRunning {
                    HStack {
                        ProgressView().controlSize(.small)
                        Text(controller.phase == .cancelled ? "Finishing cancelled preview…" : "Evaluating sample rules…")
                    }
                    Button("Cancel preview") { controller.clearPreview() }
                }
                if let error = controller.errorMessage { Text(error).foregroundStyle(.primary) }
                if let reference = controller.reference {
                    Text("Fixed sample clock: \(reference.formatted(.iso8601))").font(.callout).foregroundStyle(.secondary)
                    Text("Rules combine independently: keeping under one rule does not prevent a cleanup match under another. Edits clear the previous preview.").font(.callout)
                    ForEach($controller.drafts) { $draft in
                        editor($draft)
                    }
                    Button("Add Rule") { controller.addRule() }.disabled(controller.drafts.count >= 20)
                    if controller.drafts.isEmpty { Text("Add a rule, include it in the preview, then choose Preview.") }
                    Divider()
                    RuleResultsView(controller: controller)
                } else {
                    Text("Load the sample items to explore retention, age limits and supersession. Nothing runs automatically.").foregroundStyle(.secondary)
                }
            }
            .padding(24)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func editor(_ binding: Binding<RuleDraft>) -> some View {
        let draft = binding.wrappedValue
        let number = controller.drafts.firstIndex { $0.id == draft.id }.map { $0 + 1 } ?? 0
        return GroupBox("Rule \(number)") {
            VStack(alignment: .leading, spacing: 12) {
                Toggle("Include in preview", isOn: binding.enabled)
                Picker("Source", selection: binding.source) {
                    ForEach(controller.sources, id: \.self) { Text($0.value).tag($0) }
                }
                Picker("Rule type", selection: binding.kind) {
                    ForEach(RuleEditorKind.allCases) { Text($0.rawValue).tag($0) }
                }
                switch draft.kind {
                case .keepNewest:
                    TextField("Number to retain (1–1,000)", text: binding.keepCount)
                    Text("Retain the newest N; only older excess items match cleanup.").font(.callout)
                case .ageLimit:
                    TextField("Maximum age in hours", text: binding.ageHours)
                    Text("Elapsed time: 1 minute to 8,760 hours. Items exactly at the cutoff are kept.").font(.callout)
                case .supersession:
                    Picker("Older kind", selection: binding.olderKind) {
                        ForEach(SampleItems.kinds, id: \.self) { Text($0.value).tag($0) }
                    }
                    Picker("Newer kind", selection: binding.newerKind) {
                        ForEach(SampleItems.kinds, id: \.self) { Text($0.value).tag($0) }
                    }
                    Text("Same source and correlation key; successor must be strictly newer.").font(.callout)
                }
                Button("Remove rule") { controller.removeRule(draft.id) }
            }
            .padding(8)
        }
    }
}
