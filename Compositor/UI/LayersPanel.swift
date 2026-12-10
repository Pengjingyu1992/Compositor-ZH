import SwiftUI

struct LayersPanel: View {
    @Bindable var session: EditorSession
    /// Dragging the panel's left edge sets it, within `widths`.
    var width: CGFloat = 280
    static let widths: ClosedRange<Double> = 260...320

    @AppStorage("inspector.properties.expanded") private var propertiesExpanded = true

    var body: some View {
        VStack(spacing: 0) {
            Picker("Panel", selection: $session.showsHistory) {
                Text("Layers").tag(false)
                Text("History").tag(true)
            }
            .pickerStyle(.segmented).labelsHidden().controlSize(.small)
            .frame(maxWidth: .infinity)
            .padding(.horizontal, 12).frame(height: ToolHeaderStyle.height)
            .accessibilityIdentifier("sidebarPanel")
            Divider()
            if session.showsHistory { HistoryPanel(session: session) }
            else { layersBody }
        }
        .frame(width: width)
    }

    private var layersBody: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Text(L10n.text(session.isMaskSelected ? "Mask" : session.selectedEffect != nil ? "Layer effects" : "Layers"))
                    .font(.system(size: 12, weight: .semibold))
                Spacer()
                ImageDragHandle(session: session).frame(width: 24, height: 24)
                Text("\(session.document?.layers.count ?? 0)").font(.caption.monospacedDigit()).foregroundStyle(.tertiary)
                    .accessibilityIdentifier("layerCount")
            }.padding(.horizontal, 12).frame(height: 32)
            Divider()
            if session.document != nil {
                DisclosureGroup("Properties", isExpanded: $propertiesExpanded) {
                    LayerAppearanceControls(session: session, layerID: session.activeLayerID).id(session.activeLayerID)
                    LayerLockControls(session: session)
                }.padding(.horizontal, 12).padding(.vertical, 8)
                Divider()
            }
            if let layers = session.document?.layers, !layers.isEmpty {
                NativeLayerList(session: session)
            } else {
                VStack(spacing: 10) {
                    Image(systemName: "square.3.layers.3d").font(.system(size: 25, weight: .light))
                    Text("No layers yet").font(.callout.weight(.medium))
                    Text(L10n.text(session.document == nil ? "Create a canvas or import an image." : "Import an image or add a blank layer."))
                        .font(.caption).multilineTextAlignment(.center)
                }
                .foregroundStyle(.secondary).padding(16)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            if session.document != nil {
                Divider()
                // No spacing: each button's hit area supplies it (8 pt either side makes the 16 pt gap).
                HStack(spacing: 0) {
                    Button { session.addBlankLayer() } label: { FooterIcon(systemName: "plus.square") }
                        .help(L10n.format("New blank layer (%@)", ShortcutSettings.shared.keyLabel("n", 9, menu: true))).accessibilityLabel("New blank layer")
                        .accessibilityIdentifier("addBlankLayer").disabled(!session.canEditLayers)
                    Button { session.groupSelectedLayers() } label: { FooterIcon(systemName: "folder.badge.plus") }
                        .help(L10n.format("Group selected layers (%@)", ShortcutSettings.shared.keyLabel("g", 1, menu: true))).accessibilityLabel("New folder").disabled(!session.canGroupSelectedLayers)
                    LayerMaskMenu(session: session)
                    Menu {
                        ForEach(LayerEffectKind.allCases, id: \.self) { kind in
                            Button(L10n.text(kind.rawValue) + "…") { session.addEffect(kind) }
                        }
                    } label: { Image(systemName: "sparkles").footerHitArea() }
                        .menuStyle(.borderlessButton).fixedSize()
                        .help("Add layer effect").accessibilityLabel("Layer effects")
                        .accessibilityIdentifier("layerEffects").disabled(!session.canEditEffects)
                    Menu {
                        ForEach(AdjustmentKind.allCases, id: \.self) { kind in
                            Button(L10n.text(kind.rawValue)) { session.addAdjustment(kind) }
                        }
                    } label: { Image(systemName: "circle.lefthalf.filled").footerHitArea() }
                        .menuStyle(.borderlessButton).fixedSize().help("New adjustment layer").disabled(!session.canEditLayers)
                    Spacer()
                    Button { session.deleteLayerOrMask() } label: { FooterIcon(systemName: "trash") }
                        .help(L10n.text(session.selectedEffect != nil ? "Delete selected effect" : session.isMaskSelected ? "Delete layer mask" : session.selectedLayerIDs.count > 1 ? "Delete selected layers" : "Delete selected layer"))
                        .accessibilityLabel(L10n.text(session.selectedEffect != nil ? "Delete selected effect" : session.isMaskSelected ? "Delete layer mask" : session.selectedLayerIDs.count > 1 ? "Delete selected layers" : "Delete selected layer"))
                        .accessibilityIdentifier("deleteLayer")
                        .disabled(!session.canDeleteLayerTarget)
                }
                .buttonStyle(.plain).foregroundStyle(.secondary)
                .padding(.horizontal, 4).padding(.vertical, 4) // Icon centers align within the same side insets.
            }

        }
        .frame(width: width)
        .task(id: session.adjustmentEditingID) {
            if let id = session.adjustmentEditingID { await session.beginAdjustmentEditing(id) }
        }
    }

}

/// A footer button's icon: full strength when the button can be used, and as dim as the footer's menus (Effects,
/// Adjustments) when it can't. A plain button with its own color doesn't dim when disabled, so the footer looked
/// uneven, some disabled icons barely fading and others nearly gone.
struct FooterIcon: View {
    let systemName: String
    @Environment(\.isEnabled) private var isEnabled
    var body: some View {
        // Disabled, as dim as the menus' icons (a quarter-strength white, measured): SwiftUI halves a disabled
        // button's own color again, so the button asks for half-strength white.
        Image(systemName: systemName)
            .foregroundStyle(isEnabled ? AnyShapeStyle(.primary) : AnyShapeStyle(Color.primary.opacity(0.4)))
            .footerHitArea()
    }
}

extension View {
    /// Makes a small footer icon easier to click. The padding is the clickable area, so the
    /// footer's own spacing is reduced to match and every icon keeps its old position.
    /// (Negative padding to hand the space back does not work: the button then only answers
    /// clicks inside its shrunken frame.)
    func footerHitArea() -> some View {
        padding(.horizontal, 8).padding(.vertical, 12)
            .contentShape(Rectangle())
    }
}
