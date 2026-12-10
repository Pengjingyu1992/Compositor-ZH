import SwiftUI

struct TransformInspector: View {
    @Bindable var session: EditorSession
    private var value: LayerTransform {
        session.transformEdit?.draft ?? session.activeLayer.map { session.editedTransform(for: $0) }
            ?? LayerTransform(origin: .zero, size: CGSize(width: 1, height: 1))
    }
    @State private var showsMore = false
    private var canShowFields: Bool { session.canTransform || session.transformEdit != nil }

    var body: some View {
        HStack(spacing: 8) {
            if canShowFields {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 8) {
                        title
                        selectionOptions
                        positionFields
                        sizeFields
                        ratioLock
                        scaleField
                        rotation
                        sampling
                        flips
                        LayerArrangeMenu(session: session, compact: true)
                    }.fixedSize(horizontal: true, vertical: false)

                    HStack(spacing: 8) {
                        title
                        positionFields
                        sizeFields
                        ratioLock
                        moreButton
                    }.fixedSize(horizontal: true, vertical: false)

                    HStack(spacing: 8) {
                        title
                        moreButton
                    }.fixedSize(horizontal: true, vertical: false)
                }
            } else {
                title
                emptySelectionControls
                moreButton
            }
            Spacer(minLength: 0)
            ToolEditActions(session: session)
        }
        .font(.system(size: 11)).controlSize(.small)
        .padding(.horizontal, 10).toolHeaderBar()
        .onSubmit { submit() }
        .onExitCommand {
            session.cancelTransform()
            session.canvasFocusRequest += 1
        }
    }

    private var hasVisibleTransformContent: Bool {
        guard let document = session.document else { return false }
        let visible = document.effectiveVisibleIDs
        return document.layers.contains { !$0.isGroup && $0.asset != nil && visible.contains($0.id) }
    }

    @ViewBuilder private var emptySelectionControls: some View {
        if !hasVisibleTransformContent {
            Text("Nothing visible to transform yet.")
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .accessibilityIdentifier("transformSelectionHint")
        } else {
            Text(L10n.text(session.activeLayerID == nil ? "Select a layer to transform." : "Select a visible layer with content to transform."))
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .accessibilityIdentifier("transformSelectionHint")
        }
    }

    private var title: some View {
        Text(L10n.text(session.transformTargetsMask ? "Transform Mask" : "Transform"))
            .font(.system(size: 11, weight: .semibold))
    }

    private var moreButton: some View {
        Button { showsMore.toggle() } label: { Image(systemName: "ellipsis.circle") }
            .accessibilityLabel(Text("More Transform Options"))
            .help("More Transform Options")
            .popover(isPresented: $showsMore, arrowEdge: .bottom) {
                VStack(alignment: .leading, spacing: 10) {
                    if canShowFields {
                        HStack(spacing: 8) { positionFields; sizeFields; ratioLock }
                        HStack(spacing: 8) { scaleField; rotation; sampling }
                        Divider()
                    }
                    selectionOptions
                    HStack(spacing: 8) {
                        if canShowFields { flips }
                        LayerArrangeMenu(session: session, compact: true)
                    }
                }
                .font(.system(size: 11)).controlSize(.small)
                .padding(12)
                .onSubmit { submit() }
            }
    }

    private func submit() {
        if session.transformEdit?.persistent == true { session.commitTransform() }
        session.canvasFocusRequest += 1
    }

    private var rotation: some View {
        field("°", value: value.rotation, range: -360...360) {
            $0.rotation = $1.truncatingRemainder(dividingBy: 360)
        }.frame(width: 68).disabled(numbersDisabled)
    }

    private var sampling: some View {
        Picker("Sampling", selection: Binding(get: { value.sampling }, set: { sampling in
            change { $0.sampling = sampling }
        })) {
            ForEach(LayerSampling.allCases, id: \.self) { Text(L10n.text($0.rawValue)).tag($0) }
        }.frame(width: 148).disabled(numbersDisabled)
    }

    private var flips: some View {
        Group {
            Button("Flip H") { change { $0.flipX.toggle() } }
            Button("Flip V") { change { $0.flipY.toggle() } }
        }.disabled(numbersDisabled)
    }

    private var positionFields: some View {
        HStack(spacing: 6) {
            field("X", value: value.origin.x) { $0.origin.x = $1 }.frame(width: 62)
            field("Y", value: value.origin.y) { $0.origin.y = $1 }.frame(width: 62)
        }.disabled(numbersDisabled)
    }
    private var sizeFields: some View {
        HStack(spacing: 6) {
            TransformValueField(label: "W", value: value.size.width, range: 1...30_000, finish: finish) { resize($0, width: true) }.frame(width: 62)
            TransformValueField(label: "H", value: value.size.height, range: 1...30_000, finish: finish) { resize($0, width: false) }.frame(width: 62)
        }.disabled(numbersDisabled)
    }
    private var ratioLock: some View {
        Toggle(isOn: Binding(get: { session.locksTransformRatio != held.contains(.shift) },
                             set: { session.locksTransformRatio = $0 != held.contains(.shift) })) { Image(systemName: "link") }
            .toggleStyle(.button).help("Lock aspect ratio. Hold Shift while dragging a handle to turn it the other way.")
            .disabled(numbersDisabled)
    }
    private var selectionOptions: some View {
        HStack(spacing: 8) {
            Toggle("Auto Select", isOn: Binding(get: { session.transformAutoSelect != held.contains(.command) },
                set: { session.transformAutoSelect = $0 != held.contains(.command) }))
                .help("Select layers by clicking the canvas. Hold Command to turn it the other way while you click.")
                .accessibilityIdentifier("transformAutoSelect")
            Toggle("Show Controls", isOn: $session.showsTransformControls)
                .help(L10n.format("Show the transform box and handles (%@). When hidden, drag anywhere to move the layer.", ShortcutSettings.shared.keyLabel("h", 1, menu: true)))
        }.fixedSize()
    }
    private var scaleField: some View {
        TransformValueField(label: "Scale", suffix: "%", value: value.scalePercent(pixelSize: pixelSize), range: 0.1...30_000, finish: finish) { number in
            change { transform in
                guard number > 0 else { return }
                transform = transform.scaled(toPercent: number, pixelSize: pixelSize)
            }
        }.frame(width: 100).disabled(numbersDisabled)
    }
    private var numbersDisabled: Bool {
        (!session.canTransform && session.transformEdit == nil) || session.transformEdit?.corners != nil
    }

    /// 100% scale: the layer's pixels (a blank layer's size before this edit, so typing doesn't compound).
    private var held: NSEvent.ModifierFlags { HeldModifiers.shared.flags }
    private var pixelSize: CGSize { session.transformPixelSize ?? session.activeLayer?.size ?? value.size }
    private func field(_ label: String, value: CGFloat, range: ClosedRange<CGFloat> = -30_000...30_000,
                       set: @escaping (inout LayerTransform, CGFloat) -> Void) -> some View {
        TransformValueField(label: label, value: value, range: range, finish: finish) { number in change { set(&$0, number) } }
    }
    /// A value typed, stepped or dragged shows on the canvas as it changes, and is applied without Cancel or Apply —
    /// a transform never resamples the layer's pixels, so there is nothing to confirm — as one undo step once the
    /// field is done with it (see `finish`), as a handle drag is when it's let go. An edit already waiting for Apply —
    /// ⌘T, a distortion, selected pixels being transformed — takes it as part of that edit.
    private func change(_ update: (inout LayerTransform) -> Void) {
        if session.transformEdit == nil {
            session.beginTransform(persistent: false)
            session.transformEdit?.fromFields = true
        }
        guard var value = session.transformEdit?.draft else { return }
        update(&value)
        session.previewTransform(value)
    }
    /// A field done with its value — a drag on its label let go, or the field left (Return, Tab, a click elsewhere):
    /// what the fields changed is applied, one undo step.
    private func finish() {
        if session.transformEdit?.fromFields == true { session.commitTransform() }
    }
    private func resize(_ number: CGFloat, width: Bool) {
        change { value in
            guard number >= 1 else { return }
            if width {
                if session.locksTransformRatio { value.size.height *= number / value.size.width }
                value.size.width = number
            } else {
                if session.locksTransformRatio { value.size.width *= number / value.size.height }
                value.size.height = number
            }
        }
    }
}

private struct TransformValueField: View {
    let label: String
    var suffix: String? = nil
    let value: CGFloat
    let range: ClosedRange<CGFloat>
    /// The field is done with its value: a drag on its label let go, or the field left.
    let finish: () -> Void
    let change: (CGFloat) -> Void
    @State private var text = ""
    @State private var stepper = ArrowStepper()
    @FocusState private var focused: Bool
    var body: some View {
        HStack(spacing: 4) {
            Text(L10n.text(label)).font(.system(size: 10)).foregroundStyle(.secondary)
                .scrubbable(sensitivity: 1, value: Binding(get: { value }, set: { newValue in
                    change(newValue)
                    text = Self.formatted(Double(newValue))
                }), range: range, step: 1, onEnd: finish)
            TextField(L10n.text(label), text: $text)
                .textFieldStyle(ToolNumberFieldStyle(height: 22)).focused($focused)
                .accessibilityIdentifier("transform\(label)")
                .onAppear { sync() }
                .onChange(of: value) { if !focused { sync() } }
                .onChange(of: focused) { if !focused { finish(); sync() } }
                .onChange(of: text) {
                    if focused, let number = Double(text), number.isFinite { change(CGFloat(number)) }
                }
                // The field holds off syncing while it has focus, so as not to fight what is being typed; a step
                // is not typing, so it writes the number it applied.
                .arrowSteps(editing: focused, stepper: stepper, value: { Double(value) },
                            change: { stepped in
                                change(CGFloat(stepped))
                                text = Self.formatted(stepped)
                            })
            if let suffix { Text(L10n.text(suffix)).font(.system(size: 10)).foregroundStyle(.secondary) }
        }
    }
    private func sync() { text = Self.formatted(Double(value)) }
    /// No trailing zeros on a whole number, two decimals otherwise.
    static func formatted(_ value: Double) -> String {
        abs(value - value.rounded()) < 0.005 ? String(Int(value.rounded())) : String(format: "%.2f", value)
    }
}
