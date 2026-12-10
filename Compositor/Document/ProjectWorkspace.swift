import AppKit
import Observation
import UniformTypeIdentifiers

@MainActor
final class ProjectTab: Identifiable {
    let id = UUID()
    let session: EditorSession
    let controller: ProjectController
    let defaultName: String
    var title: String { session.projectURL?.deletingPathExtension().lastPathComponent ?? defaultName }
    init(name: String, recoveryStore: RecoveryStore? = nil) {
        defaultName = name
        session = EditorSession()
        controller = ProjectController(session: session)
        if let recoveryStore { session.recovery = RecoveryCoordinator(session: session, title: name, store: recoveryStore) }
    }
}

@MainActor @Observable
final class ProjectWorkspace {
    let recoveryStore: RecoveryStore?
    private(set) var tabs: [ProjectTab] = []
    private(set) var selectedID: UUID {
        didSet { tabs.first { $0.id == selectedID }?.session.canvasOnly = canvasOnly }
    }
    /// Canvas-only mode belongs to the editor window, including newly opened tabs.
    var canvasOnly = false {
        didSet { for tab in tabs { tab.session.canvasOnly = canvasOnly } }
    }
    var isManaging = false
    var showsRecoveryNotice = false
    @ObservationIgnored private var checkedRecovery = false
    @ObservationIgnored weak var window: NSWindow?
    @ObservationIgnored private var nextNumber = 2
    var current: ProjectTab { tabs.first { $0.id == selectedID } ?? tabs[0] }
    var canSwitch: Bool {
        let s = current.session
        return !isManaging && s.canStartProjectOperation && s.hueSaturation == nil && s.filterEdit == nil
            && s.gradientEdit == nil && s.pixelMove == nil && s.colorPicker == nil
    }
    init(recoveryStore: RecoveryStore? = nil) {
        self.recoveryStore = recoveryStore
        let first = ProjectTab(name: L10n.text("Untitled"), recoveryStore: recoveryStore)
        first.session.skipsInitialClipboardCanvasSize = true
        tabs = [first]; selectedID = first.id
        first.controller.workspace = self
    }
    @discardableResult
    func addTab(reuseEmpty: Bool = true, name: String? = nil) -> ProjectTab {
        if reuseEmpty, tabs.count == 1, current.session.document == nil { return current }
        let tab = ProjectTab(name: name ?? L10n.format("Untitled %lld", nextNumber), recoveryStore: recoveryStore)
        nextNumber += 1
        tab.controller.workspace = self; tab.controller.window = window
        tabs.append(tab); selectedID = tab.id
        return tab
    }
    /// Publish a fully opened staging tab only after its caller's authorization and conflict checks pass.
    @discardableResult
    func adoptOpenedTab(_ tab: ProjectTab) -> Bool {
        guard canSwitch, tab.session.document != nil, !tabs.contains(where: { $0.id == tab.id }) else { return false }
        tab.controller.workspace = self; tab.controller.window = window
        if tab.session.recovery == nil, let recoveryStore {
            tab.session.recovery = RecoveryCoordinator(session: tab.session, title: tab.title, store: recoveryStore)
        }
        if tabs.count == 1, current.session.document == nil { tabs.removeAll() }
        tabs.append(tab); selectedID = tab.id
        return true
    }
    /// Reorders a tab by dragging it in the strip. Chrome, not a document edit, so it never touches undo.
    /// `index` is where the tab should land in the final order, clamped to the array's bounds.
    func moveTab(_ id: UUID, to index: Int) {
        guard let from = tabs.firstIndex(where: { $0.id == id }) else { return }
        let target = min(max(0, index), tabs.count - 1)
        guard target != from else { return }
        let tab = tabs.remove(at: from)
        tabs.insert(tab, at: target)
    }
    func select(_ id: UUID) {
        guard id != selectedID, canSwitch, tabs.contains(where: { $0.id == id }) else { return }
        current.session.commitTransform()
        selectedID = id
        current.controller.window = window
        current.controller.resumeExternalChangeCheck()
    }
    func newCanvas() {
        guard canSwitch else { return }
        current.session.commitTransform()
        if tabs.count == 1, current.session.document == nil {
            current.session.showFamilyCanvasSetup = true
        } else {
            addTab(reuseEmpty: false).session.showFamilyCanvasSetup = true
        }
    }
    @discardableResult
    func open(_ suppliedURL: URL? = nil) async -> Bool {
        guard canSwitch else { return false }
        isManaging = true
        defer { isManaging = false }
        var urls = suppliedURL.map { [$0] } ?? []
        if urls.isEmpty {
            let panel = NSOpenPanel()
            panel.allowedContentTypes = [.compositorProject]
            panel.allowsMultipleSelection = true
            panel.treatsFilePackagesAsDirectories = false
            let response = if let window { await panel.beginSheetModal(for: window) } else { await panel.begin() }
            guard response == .OK else { return false }
            urls = panel.urls
        }
        var opened = false
        for url in urls { opened = await loadProject(url) || opened }
        return opened
    }
    private func loadProject(_ url: URL) async -> Bool {
        if let existing = tabs.first(where: { $0.session.projectURL?.resolvingSymlinksInPath() == url.resolvingSymlinksInPath() }) {
            selectedID = existing.id; return true
        }
        // Load into an unattached session, so a failed open never leaves a broken tab.
        let tab = ProjectTab(name: url.deletingPathExtension().lastPathComponent, recoveryStore: recoveryStore)
        tab.controller.window = window
        guard await tab.controller.open(url) else { return false }
        if tabs.count == 1, current.session.document == nil { tabs.removeAll() }
        tab.controller.workspace = self; tabs.append(tab); selectedID = tab.id
        return true
    }
    func checkRecoveryCopies() async {
        guard !checkedRecovery, let recoveryStore else { return }
        checkedRecovery = true
        do { showsRecoveryNotice = try await recoveryStore.entries().contains { $0.record?.closedNormally != true } }
        catch { current.session.recoveryError = error.localizedDescription }
    }

    /// Capture open coordinators before awaiting. Dismissing an error must not abandon its pending checkpoint.
    func retryFailedRecoveryCopies() async {
        let coordinators = tabs.compactMap { $0.session.recovery }
        for coordinator in coordinators { await coordinator.flush() }
    }
    /// A recovered draft gets its own document identity and is saved explicitly by the user.
    func installRecovery(_ snapshot: ProjectSnapshot, title: String) -> ProjectTab {
        let source = snapshot.manifest
        let manifest = ProjectManifest(version: source.version, resolution: source.resolution, documentID: UUID(), width: source.width,
            height: source.height, activeLayerID: source.activeLayerID, layers: source.layers, guides: source.guides, animation: source.animation)
        let recovered = ProjectSnapshot(manifest: manifest, images: snapshot.images, masks: snapshot.masks, filterStacks: snapshot.filterStacks)
        let tab = ProjectTab(name: L10n.format("Recovered %@", title), recoveryStore: recoveryStore)
        tab.controller.workspace = self; tab.controller.window = window
        tab.session.installProject(recovered, from: nil)
        tab.session.history.markUnsaved()
        if tabs.count == 1, current.session.document == nil { tabs.removeAll() }
        tabs.append(tab); selectedID = tab.id
        return tab
    }
    func close(_ id: UUID) async {
        guard canSwitch, let tab = tabs.first(where: { $0.id == id }) else { return }
        isManaging = true
        defer { isManaging = false }
        tab.controller.window = window
        guard await tab.controller.confirmQuit() else { return }
        await tab.session.finishBatchExport()
        await tab.session.recovery?.finishNormally()
        removeTab(id)
    }
    func removeTab(_ id: UUID) {
        guard let index = tabs.firstIndex(where: { $0.id == id }) else { return }
        tabs.remove(at: index)
        if tabs.isEmpty { _ = addTab(reuseEmpty: false) }
        else if selectedID == id { selectedID = tabs[min(index, tabs.count-1)].id }
    }
    /// The order Quit (and closing the window) asks about unsaved projects: the tab on screen first,
    /// then the rest left to right, so it never jumps to another project before the one you're viewing.
    var quitOrder: [ProjectTab] { [current] + tabs.filter { $0.id != current.id } }
    private func finishTextEditing() -> Bool {
        for tab in quitOrder where tab.session.textDraft != nil {
            guard tab.session.finishText() else { return false }
        }
        return true
    }
    /// Readies the project on screen for quitting or closing, rather than refusing over what's in progress. Edits on
    /// the canvas (a gradient waiting for Apply, pixels being moved) are applied, as switching tools does; an open dialog
    /// (a filter, Levels, Hue/Saturation, the color picker…) is cancelled, as its Cancel button would, so nothing is
    /// applied that wasn't OK'd.
    func settlePendingEdits() async {
        let session = current.session
        if session.gradientEdit != nil { await session.commitGradient() }
        if session.pixelMove != nil { await session.finishPixelMove() }
        session.pathEditing = nil
        session.cancelFilter()
        session.cancelLiquify()
        session.cancelFilterStack()
        session.cancelFillLayer()
        session.cancelEdgeRefinement()
        session.cancelBatchExport()
        session.cancelHueSaturation()
        session.cancelLevels()
        session.finishAdjustmentEditing(commit: false)
        session.finishEffectsEditing(commit: false)
        session.cancelColorRange()
        session.showsPrintSetup = false
        session.selectionAmountOperation = nil
        if session.colorPicker != nil { session.closeColorPicker(commit: false) }
    }
    func confirmQuit() async -> Bool {
        guard !isManaging, finishTextEditing() else { return false }
        await settlePendingEdits()
        guard canSwitch else { NSSound.beep(); return false }
        isManaging = true; defer { isManaging = false }
        for tab in quitOrder {
            selectedID = tab.id; tab.controller.window = window
            guard await tab.controller.confirmQuit() else { return false }
        }
        for tab in tabs {
            await tab.session.finishBatchExport()
            await tab.session.recovery?.finishNormally()
        }
        return true
    }
    func closeWindow(_ window: NSWindow) async {
        guard await confirmQuit() else { return }
        tabs.removeAll(); _ = addTab(reuseEmpty: false)
        window.close()
    }

    /// Capture the destination before asynchronous provider loading. Dock/new-tab
    /// drops create one project per image; existing-tab drops add image layers.
    func receive(_ urls: [URL], into destination: UUID? = nil, at point: CGPoint? = nil) async {
        let files = urls.map { ($0, $0.startAccessingSecurityScopedResource()) }
        defer { for (url, scoped) in files where scoped { url.stopAccessingSecurityScopedResource() } }
        while !canSwitch {
            if Task.isCancelled { return }
            try? await Task.sleep(for: .milliseconds(30))
        }
        isManaging = true; defer { isManaging = false }
        for url in urls {
            if url.pathExtension.lowercased() == "comp" { _ = await loadProject(url); continue }
            let tab: ProjectTab
            if let destination {
                guard let existing = tabs.first(where: { $0.id == destination }) else { continue }
                tab = existing
            } else { tab = addTab() }
            selectedID = tab.id
            await tab.session.importImages([url], at: point)
        }
    }
    func receiveProviders(_ providers: [NSItemProvider], into destination: UUID? = nil, at point: CGPoint? = nil) async {
        let revisions = Dictionary(uniqueKeysWithValues: tabs.map { ($0.id, $0.session.history.currentRevision) })
        defer {
            // A background window can accept a drop without becoming the keyboard target.
            // Focus only after a successful import, so Delete acts on the newly selected layer.
            let session = current.session
            if session.activeLayer != nil, revisions[selectedID] != session.history.currentRevision {
                if let window {
                    window.makeKeyAndOrderFront(nil)
                    NSApp.activate(ignoringOtherApps: true)
                }
                session.canvasFocusRequest += 1
            }
        }
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(Self.layerType) {
                let data: Data? = await withCheckedContinuation { continuation in
                    provider.loadDataRepresentation(forTypeIdentifier: Self.layerType) { data, _ in continuation.resume(returning: data) }
                }
                if let data, let value = String(data: data, encoding: .utf8), let id = UUID(uuidString: value.trimmingCharacters(in: .whitespacesAndNewlines)) {
                    await copyLayer(id, into: destination, at: point)
                }
            } else {
                await ImageFileDrop.importProviders([provider], into: current.session, at: point, workspace: self, destination: destination)
            }
        }
    }
    static let layerType = "com.compositor.layer-row"
    /// Cmd-V with a whole layer copied: pastes it complete — a copy above it in its own project, or brought over as
    /// dragging it onto this tab does. False when there is none, and Paste goes on with pixels.
    func pasteCopiedLayer() -> Bool {
        let count = NSPasteboard.general.changeCount
        guard let source = tabs.first(where: { $0.session.copiedLayer?.changeCount == count }),
              let copied = source.session.copiedLayer?.ids, let layers = source.session.document?.layers else { return false }
        let ids = copied.filter { id in layers.contains { $0.id == id } }
        guard !ids.isEmpty else { return false }
        if source.id == selectedID {
            guard source.session.canEditLayers else { return false }
            source.session.duplicateLayers(ids, editName: "Paste")
            return true
        }
        let destination = selectedID
        Task { await copyLayers(ids, into: destination) }
        return true
    }
    func copyLayer(_ id: UUID, into destination: UUID?, at point: CGPoint? = nil) async {
        await copyLayers([id], into: destination, at: point)
    }
    /// Copies layers (folders with all they hold) into another project, or a new one, as one undo step there. Several
    /// keep where they sit relative to each other, centered on `point` or the canvas as a whole.
    func copyLayers(_ ids: [UUID], into destination: UUID?, at point: CGPoint? = nil) async {
        guard let id = ids.first, canSwitch, let sourceTab = tabs.first(where: { $0.session.document?.layers.contains(where: { $0.id == id }) == true }),
              sourceTab.session.canEditLayers, let snapshot = sourceTab.session.projectSnapshot(),
              let sourceDocument = sourceTab.session.document else { return }
        if let destination, destination == sourceTab.id { return }
        let target: ProjectTab
        if let destination {
            guard let existing = tabs.first(where: { $0.id == destination }), existing.session.canStartProjectOperation else { return }
            target = existing
        } else { target = addTab(reuseEmpty: false) }
        guard target.session.document == nil || target.session.canEditLayers else { return }
        let included = ids.reduce(into: Set(ids)) { $0.formUnion(sourceTab.session.descendantIDs(of: $1)) }
        var copied = sourceDocument.layers.filter { included.contains($0.id) }
        let used = target.session.document?.layers.reduce(0) { $0 + ($1.asset.map { $0.image.width * $0.image.height } ?? 0) } ?? 0
        let added = copied.reduce(0) { $0 + ($1.asset.map { $0.image.width * $0.image.height } ?? 0) }
        guard used + added <= DocumentLimits.documentPixelBudget else { target.session.importError = L10n.format("The copied layers exceed this project’s %lld-megapixel limit.", DocumentLimits.documentBudgetMegapixels); return }
        isManaging = true
        sourceTab.session.isProjectBusy = true
        target.session.isProjectBusy = true
        defer {
            isManaging = false
            sourceTab.session.isProjectBusy = false
            target.session.isProjectBusy = false
        }
        do {
            for i in copied.indices where copied[i].maskSourceID.map({ !included.contains($0) }) == true {
                if copied[i].adjustment != nil { copied[i].maskSourceID = nil; continue }
                let layerID = copied[i].id
                copied[i].asset = try await Task.detached(priority: .userInitiated) { try LiveMaskBaker.bake(snapshot, target: layerID) }.value
                copied[i].filterStack = nil
                copied[i].maskSourceID = nil
            }
            let mapping = Dictionary(uniqueKeysWithValues: copied.map { ($0.id, UUID()) })
            let size = target.session.document?.size ?? sourceDocument.size
            let pictured = copied.filter { !$0.isGroup }.map { CGRect(origin: $0.transform.origin, size: $0.transform.size) }
            let anchor = ids.count == 1 || pictured.isEmpty
                ? copied.first(where: { $0.id == id })?.transform.center ?? CGPoint(x: sourceDocument.size.width/2, y: sourceDocument.size.height/2)
                : { let r = pictured.dropFirst().reduce(pictured[0]) { $0.union($1) }; return CGPoint(x: r.midX, y: r.midY) }()
            let center = point ?? CGPoint(x: size.width/2, y: size.height/2)
            let layers = copied.map { layer -> ImageLayer in
                var transform = layer.transform
                transform.origin.x += center.x-anchor.x; transform.origin.y += center.y-anchor.y
                var mask = layer.mask
                mask?.placement?.origin.x += center.x-anchor.x; mask?.placement?.origin.y += center.y-anchor.y
                return ImageLayer(id: mapping[layer.id]!, asset: layer.asset, name: layer.name, isVisible: layer.isVisible,
                    transform: transform, parentID: layer.parentID.flatMap { mapping[$0] }, isGroup: layer.isGroup,
                    opacity: layer.opacity, blendMode: layer.blendMode, mask: mask, maskSourceID: layer.maskSourceID.flatMap { mapping[$0] }, adjustment: layer.adjustment, shape: layer.shape, effects: layer.effects, text: layer.text, fill: layer.fill, filterStack: layer.filterStack)
            }
            guard EditorSession.fitsFilterResources((target.session.document?.layers ?? []) + layers) else { throw ProjectError.tooLarge }
            target.session.isProjectBusy = false
            target.session.beginEdit("Copy Layers from Project")
            if target.session.document == nil { target.session.createDocument(width: Int(size.width), height: Int(size.height)) }
            target.session.document?.layers.append(contentsOf: layers)
            target.session.activeLayerID = mapping[id]
            target.session.selectedLayerIDs = Set(ids.compactMap { mapping[$0] })
            target.session.endEdit()
            selectedID = target.id
        } catch { target.session.importError = error.localizedDescription }
    }
}
