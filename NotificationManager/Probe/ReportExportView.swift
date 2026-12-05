import AppKit
import SwiftUI
import UniformTypeIdentifiers

struct ReportExportView: View {
    let preview: ReportExport.Preview
    @Environment(\.dismiss) private var dismiss
    @State private var isSaving = false
    @State private var saveFailed = false

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Sanitized report preview").font(.title2.bold())
            Text("Only the JSON shown below will be saved. Exposed text, raw identifiers, links and process paths are excluded.")
            ScrollView([.vertical, .horizontal]) {
                Text(verbatim: String(decoding: preview.data, as: UTF8.self))
                    .font(.system(.body, design: .monospaced))
                    .textSelection(.enabled)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if saveFailed { Text("The report could not be saved. Choose another location and try again.") }
            HStack {
                Button("Close") { dismiss() }
                    .keyboardShortcut(.cancelAction)
                Spacer()
                Button("Save JSON…") { save() }
                    .keyboardShortcut(.defaultAction)
            }
            .disabled(isSaving)
        }
        .padding(24)
        .frame(width: 600, height: 520)
        .interactiveDismissDisabled(isSaving)
    }

    private func save() {
        // Native save panel, not an automatic export or a raw tree dump.
        // https://developer.apple.com/documentation/appkit/nssavepanel
        let panel = NSSavePanel()
        panel.allowedContentTypes = [.json]
        panel.nameFieldStringValue = "notification-manager-probe.json"
        panel.canCreateDirectories = true
        isSaving = true
        saveFailed = false
        panel.begin { response in
            isSaving = false
            guard response == .OK else { return }
            do {
                guard try ReportExport.save(preview, to: panel.url) else { saveFailed = true; return }
                dismiss()
            } catch { saveFailed = true }
        }
    }
}
