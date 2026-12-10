import SwiftUI

struct BatchExportSheet: View {
    @Bindable var session: EditorSession
    let draft: BatchExportDraft
    @State private var options = BatchExportOptions()
    @State private var sizes = "0, 1080, 2048"
    private var resolved: BatchExportOptions {
        var value = options
        value.longSides = sizes.split(separator: ",", omittingEmptySubsequences: false).compactMap { Int($0.trimmingCharacters(in: .whitespaces)) }
        if value.longSides.count != sizes.split(separator: ",", omittingEmptySubsequences: false).count { value.longSides = [] }
        return value
    }
    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Batch Export").font(.title2)
            Toggle("Export Selected Layers Individually", isOn: $options.individualLayers).disabled(draft.selected.isEmpty)
            Picker("Format", selection: $options.format) { ForEach(BatchExportFormat.allCases, id: \.self) { Text($0.rawValue).tag($0) } }
            TextField("Long Sides", text: $sizes)
            Text("Comma-separated pixel sizes. 0 keeps the original size; the aspect ratio is preserved.").font(.caption).foregroundStyle(.secondary)
            HStack {
                Button("Web") { sizes = "1080, 1600, 2048" }
                Button("Thumbnail") { sizes = "256, 512" }
                Button("Original") { sizes = "0" }
            }
            TextField("Filename Prefix", text: $options.prefix)
            if options.format == .jpeg { HStack { Text("Quality"); Slider(value: $options.quality, in: 0...1) } }
            Text("Files use prefix + layer/project name + width × height. Each export creates a new folder; existing files are preserved. JPEG uses a white background.").font(.caption).foregroundStyle(.secondary)
            HStack {
                Spacer()
                Button("Close") { session.cancelBatchExport() }.configuredNativeShortcut(.escape)
                Button("Choose Folder and Export…") {
                    let panel = NSOpenPanel(); panel.canChooseFiles = false; panel.canChooseDirectories = true; panel.allowsMultipleSelection = false; panel.canCreateDirectories = true
                    let exportOptions = resolved
                    panel.begin { response in
                        if response == .OK, let url = panel.url { session.startBatchExport(exportOptions, folder: url, draftID: draft.id) }
                    }
                }.disabled(!resolved.isValid || session.batchExportRunning)
            }
        }.padding(24).frame(width: 520)
            .onDisappear { if session.batchExportDraft?.id == draft.id { session.cancelBatchExport() } }
    }
}


struct BackgroundBatchExportBar: View {
    let tabs: [ProjectTab]
    var body: some View {
        let jobs = tabs.filter { $0.session.batchExportRunning || $0.session.batchExportResult != nil || $0.session.batchExportError != nil }
        if !jobs.isEmpty {
            VStack(alignment: .leading, spacing: 5) {
                ForEach(jobs) { tab in
                    let session = tab.session
                    HStack(spacing: 8) {
                        Text(tab.title).fontWeight(.medium).lineLimit(1)
                        if session.batchExportRunning {
                            if session.batchExportTotal > 0 {
                                ProgressView(value: Double(session.batchExportCompleted), total: Double(session.batchExportTotal)).frame(width: 84)
                                Text(L10n.format("Exporting %lld of %lld files", session.batchExportCompleted, session.batchExportTotal))
                            } else { ProgressView().controlSize(.small) }
                            Spacer()
                            Button("Cancel Export") { session.stopBatchExport() }
                        } else {
                            Text(session.batchExportError ?? session.batchExportResult ?? "").lineLimit(1).textSelection(.enabled)
                            Spacer()
                            Button("Close") { session.batchExportResult = nil; session.batchExportError = nil }
                        }
                    }.controlSize(.small)
                }
            }.font(.caption).padding(.horizontal, 10).padding(.vertical, 5).background(.regularMaterial)
        }
    }
}
