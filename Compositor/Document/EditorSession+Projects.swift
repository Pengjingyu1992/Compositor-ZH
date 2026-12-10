import Foundation
import CoreGraphics

extension EditorSession {
    func projectSnapshot() -> ProjectSnapshot? {
        guard let document else { return nil }
        var images: [UUID: ImportedImage] = [:]
        var masks: [UUID: ImportedImage] = [:]
        var stacks: [UUID: LayerFilterStack] = [:]
        let layers = document.layers.map { layer in
            if let asset = layer.asset { images[layer.id] = asset }
            if let mask = layer.mask { masks[layer.id] = mask.asset }
            if let stack = layer.filterStack { stacks[layer.id] = stack }
            return ProjectLayerRecord(id: layer.id, name: layer.name, isVisible: layer.isVisible,
                transform: layer.transform, imageFile: layer.asset == nil ? nil : "\(layer.id.uuidString).png", parentID: layer.parentID, isGroup: layer.isGroup, opacity: layer.opacity, blendMode: layer.blendMode, maskFile: layer.mask == nil ? nil : "\(layer.id.uuidString).mask.png", maskEnabled: layer.mask?.isEnabled, maskSourceID: layer.maskSourceID, adjustment: layer.adjustment, maskPlacement: layer.mask?.placement, maskLinked: layer.mask?.isLinked, shape: layer.liveShape?.style, effects: layer.effects, text: layer.liveText?.style, fill: layer.liveFill?.style, vectorMask: layer.mask?.vector, editableFilters: layer.filterStack.map { LayerFilterStackRecord(layerID: layer.id, stack: $0) })
        }
        let version = images.values.contains(where: { $0.originalPNG != nil }) ? 17
            : document.animation == nil ? (stacks.values.map(\.minimumProjectVersion).max() ?? 13) : 16
        return ProjectSnapshot(manifest: ProjectManifest(version: version, resolution: document.resolution, documentID: document.id, width: document.width,
            height: document.height, activeLayerID: activeLayerID, layers: layers,
            guides: document.guides.isEmpty ? nil : document.guides, animation: document.animation), images: images, masks: masks, filterStacks: stacks, displayedAnimationFrameID: document.currentAnimationFrameID)
    }

    /// Called only after the entire package has successfully validated and loaded.
    func installProject(_ snapshot: ProjectSnapshot, from url: URL?) {
        invalidateImportDestination()
        stopAnimation()
        cancelFilterStack()
        cancelLiquify()
        collapsedGroupIDs = []
        isMaskSelected = false
        cancelCrop()
        pathEditing = nil
        guideDrag = nil
        let manifest = snapshot.manifest
        transformEdit = nil
        document = CanvasDocument(id: manifest.documentID, width: manifest.width, height: manifest.height,
            layers: snapshot.documentLayers, resolution: manifest.resolution ?? 72, guides: manifest.guides ?? [])
        document?.animation = manifest.animation
        activeLayerID = manifest.activeLayerID
        projectURL = url
        renamingLayerID = nil
        history.reset()
        recoveryError = nil
        viewport.fit(documentSize: document!.size)
    }

    /// Replaces the document with what its package holds now, after something else wrote it. Unlike `installProject`
    /// it keeps the viewport, the collapsed folders and the selection where those layers still exist, so the
    /// reload is invisible beyond the change itself. Undo history is session-only and starts over, as after an open.
    func reloadProject(_ snapshot: ProjectSnapshot) {
        guard let url = projectURL else { return }
        let viewport = self.viewport
        let collapsed = collapsedGroupIDs
        let active = activeLayerID
        let selected = selectedLayerIDs
        installProject(snapshot, from: url)
        self.viewport = viewport
        let ids = Set(snapshot.manifest.layers.map(\.id))
        collapsedGroupIDs = collapsed.intersection(ids)
        if let active, ids.contains(active) {
            activeLayerID = active
            selectedLayerIDs = selected.intersection(ids).union([active])
        }
    }

    func clearProject() {
        invalidateImportDestination()
        stopAnimation()
        cancelFilterStack()
        cancelLiquify()
        pathEditing = nil
        collapsedGroupIDs = []
        isMaskSelected = false
        cancelCrop()
        transformEdit = nil
        guideDrag = nil
        document = nil
        activeLayerID = nil
        renamingLayerID = nil
        projectURL = nil
        recoveryError = nil
        history.reset()
    }

    func createNewProject(width: Int, height: Int, resolution: Double = 72, background: CGColor? = nil) {
        guard !isProjectBusy, !isImporting, (1...DocumentLimits.maxSide).contains(width), (1...DocumentLimits.maxSide).contains(height) else { return }
        guard background == nil || width * height <= DocumentLimits.maxSurfacePixels else { return }
        clearProject()
        createDocument(width: width, height: height, emptyLayer: true, resolution: resolution, background: background)
    }
}

extension ProjectSnapshot {
    /// The layers the manifest records, each with its pixels, mask, effects and live text or shape. Opening a project
    /// and the edits that rebuild the document from a snapshot (canvas and image size, crop, trim) all build them here,
    /// so none of them leaves part of a layer behind.
    var documentLayers: [ImageLayer] {
        manifest.layers.map {
            ImageLayer(id: $0.id, asset: images[$0.id], name: $0.name,
                       isVisible: $0.isVisible, transform: $0.transform, parentID: $0.parentID, isGroup: $0.isGroup == true, opacity: $0.opacity ?? 1, blendMode: $0.blendMode ?? .normal, mask: mask(for: $0), maskSourceID: $0.maskSourceID, adjustment: $0.adjustment,
                       shape: LayerShape.loaded($0.shape, image: images[$0.id]?.image),
                       effects: $0.effects,
                       text: LayerText.loaded($0.text, image: images[$0.id]?.image),
                       fill: LayerFill.loaded($0.fill, image: images[$0.id]?.image), filterStack: filterStacks[$0.id])
        }
    }
}
