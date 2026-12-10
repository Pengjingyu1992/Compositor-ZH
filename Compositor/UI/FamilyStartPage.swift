import SwiftUI
import AppKit

/// The Mac family start surface; it owns no project state. A host supplies its existing commands.
struct FamilyStartPage: View {
    let title: String
    let detail: String
    let icon: String
    let primary: String
    let secondary: String
    var recents: [URL]
    var extraTitle: String? = nil
    let primaryAction: () -> Void
    let secondaryAction: () -> Void
    let openRecent: (URL) -> Void
    var extraAction: (() -> Void)? = nil
    let removeRecent: (Set<URL>) -> Void
    @State private var managingRecents = false
    @State private var selectedRecents: Set<URL> = []

    @Environment(\.colorScheme) private var scheme
    private var dark: Bool { scheme == .dark }
    static func surface(_ dark: Bool) -> Color {
        dark ? Color(red: 30/255, green: 30/255, blue: 32/255) : Color(red: 245/255, green: 245/255, blue: 247/255)
    }

    var body: some View {
        GeometryReader { proxy in
            ScrollView {
                VStack(alignment: .leading, spacing: 17) {
                    HStack(spacing: 13) {
                        if let url = Bundle.main.url(forResource: icon, withExtension: "icns"), let image = NSImage(contentsOf: url) {
                            Image(nsImage: image).resizable().scaledToFit().frame(width: 58, height: 58)
                                .accessibilityHidden(true)
                        }
                        VStack(alignment: .leading, spacing: 3) {
                            Text(title).font(.system(size: 22, weight: .semibold)).accessibilityAddTraits(.isHeader)
                            Text(detail).font(.system(size: 12)).foregroundStyle(.secondary)
                        }
                    }
                    HStack(spacing: 10) {
                        action(primary, main: true, run: primaryAction).accessibilityIdentifier("familyStart.primary")
                        action(secondary, main: false, run: secondaryAction).accessibilityIdentifier("familyStart.open")
                    }
                    Divider()
                    VStack(alignment: .leading, spacing: 6) {
                        HStack {
                            Text("最近使用").font(.system(size: 13, weight: .semibold)).accessibilityAddTraits(.isHeader)
                            Spacer()
                            Button(managingRecents ? L10n.text("完成") : L10n.text("管理")) {
                                managingRecents.toggle()
                                selectedRecents.removeAll()
                            }.buttonStyle(.link).font(.system(size: 12))
                                .disabled(recents.isEmpty && !managingRecents)
                        }
                        if managingRecents {
                            let allSelected = !recents.isEmpty && Set(recents).isSubset(of: selectedRecents)
                            Text("每 30 天自动清除记录，不删除文件。")
                                .font(.system(size: 11)).foregroundStyle(.secondary)
                            HStack {
                                Button(allSelected ? L10n.text("取消全选") : L10n.text("全选")) {
                                    selectedRecents = allSelected ? [] : Set(recents)
                                }.disabled(recents.isEmpty)
                                Button("移除所选") {
                                    removeRecent(selectedRecents.intersection(recents))
                                    selectedRecents.removeAll()
                                }.disabled(selectedRecents.isDisjoint(with: recents))
                                Spacer()
                            }.font(.system(size: 12))
                        }
                        if recents.isEmpty {
                            Text("暂无最近使用记录。")
                                .font(.system(size: 12)).foregroundStyle(.secondary).padding(.vertical, 8)
                        } else {
                            ForEach(managingRecents ? recents : Array(recents.prefix(5)), id: \.self) { url in
                                if managingRecents {
                                    Toggle(isOn: Binding(get: { selectedRecents.contains(url) }, set: { value in
                                        if value { selectedRecents.insert(url) } else { selectedRecents.remove(url) }
                                    })) {
                                        Text(url.lastPathComponent).lineLimit(1).truncationMode(.middle)
                                    }.toggleStyle(.checkbox).font(.system(size: 13))
                                        .help(url.path)
                                } else {
                                Button { openRecent(url) } label: {
                                    HStack(spacing: 9) {
                                        Image(systemName: "doc").foregroundStyle(.secondary).accessibilityHidden(true)
                                        Text(url.lastPathComponent).lineLimit(1).truncationMode(.middle)
                                        Spacer()
                                    }
                                    .font(.system(size: 13)).frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(.vertical, 6).contentShape(Rectangle())
                                }
                                .buttonStyle(.plain).help(url.path)
                                }
                            }
                        }
                    }
                    if let extraTitle, let extraAction {
                        Button(extraTitle, action: extraAction).buttonStyle(.link).font(.system(size: 12))
                    }
                }
                .padding(24)
                .frame(maxWidth: 500)
                .background(dark ? Color(red: 38/255, green: 38/255, blue: 40/255) : Color(red: 252/255, green: 252/255, blue: 253/255), in: RoundedRectangle(cornerRadius: 18, style: .continuous))
                .overlay { RoundedRectangle(cornerRadius: 18, style: .continuous).strokeBorder(.primary.opacity(dark ? 0.12 : 0.09)).allowsHitTesting(false) }
                .padding(.horizontal, 24)
                .padding(.top, min(150, max(15, (proxy.size.height - 392) * 0.38)))
                .padding(.bottom, 16)
                .frame(maxWidth: .infinity)
            }
        }
        .background(Self.surface(dark).ignoresSafeArea(edges: .top))
        .accessibilityIdentifier("familyStart")
    }

    private func action(_ title: String, main: Bool, run: @escaping () -> Void) -> some View {
        Button(action: run) { Text(title) }
            .buttonStyle(FamilyGlassAction(prominent: main, dark: dark))
    }
}

/// Manage the app's system recent menu without touching any referenced file.
@MainActor
enum FamilyRecentMaintenance {
    private static let sweepKey = "FamilyRecentLastSweep"
    private static let interval: TimeInterval = 30 * 24 * 60 * 60

    static func check(now: Date = Date(), defaults: UserDefaults = .standard,
                      clear: (() -> Void)? = nil) {
        if let last = defaults.object(forKey: sweepKey) as? Date {
            let elapsed = now.timeIntervalSince(last)
            if elapsed >= 0 && elapsed < interval { return }
            if elapsed >= interval {
                if let clear { clear() } else { clearAll() }
            }
        }
        defaults.set(now, forKey: sweepKey)
    }

    private static let hiddenKey = "FamilyRecentHiddenPaths"

    private static func key(_ url: URL) -> String { url.standardizedFileURL.path }

    static func visible() -> [URL] {
        let hidden = Set(UserDefaults.standard.stringArray(forKey: hiddenKey) ?? [])
        return NSDocumentController.shared.recentDocumentURLs.filter { !hidden.contains(key($0)) }
    }

    static func note(_ url: URL) {
        var hidden = Set(UserDefaults.standard.stringArray(forKey: hiddenKey) ?? [])
        if hidden.remove(key(url)) != nil {
            UserDefaults.standard.set(hidden.sorted(), forKey: hiddenKey)
        }
        NSDocumentController.shared.noteNewRecentDocumentURL(url)
    }

    static func clearAll() {
        // Preserve the hidden snapshot while macOS updates its recent-document service.
        remove(Set(NSDocumentController.shared.recentDocumentURLs))
        NSDocumentController.shared.clearRecentDocuments(nil)
    }

    static func remove(_ urls: Set<URL>) {
        guard !urls.isEmpty else { return }
        // AppKit has no public single-item removal. Filter the app's Home and File
        // menus, leaving other apps and the shared Finder history untouched.
        let active = Set(NSDocumentController.shared.recentDocumentURLs.map(key))
        var hidden = Set(UserDefaults.standard.stringArray(forKey: hiddenKey) ?? []).intersection(active)
        hidden.formUnion(urls.map(key))
        UserDefaults.standard.set(hidden.sorted(), forKey: hiddenKey)
    }
}

/// Keep Home's primary action identifiable even when the window isn't key.
/// The solid accent remains legible with reduced transparency and older macOS.
private struct FamilyGlassAction: ButtonStyle {
    let prominent: Bool
    let dark: Bool
    @Environment(\.accessibilityReduceTransparency) private var reducedTransparency
    @Environment(\.isEnabled) private var enabled
    @State private var hovered = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 13, weight: .medium))
            .foregroundStyle(prominent ? Color.white : Color.primary)
            .frame(minWidth: 120, minHeight: 32)
            .background {
                if prominent {
                    Capsule().fill(Color(red: 0, green: 114/255, blue: 230/255))
                        .overlay { Capsule().strokeBorder(.white.opacity(hovered ? 0.3 : 0.1)) }
                } else if #available(macOS 26.0, *), !reducedTransparency {
                    Capsule().fill(.clear)
                        .glassEffect(.regular.interactive(), in: Capsule())
                } else {
                    Capsule().fill(.primary.opacity(dark ? 0.10 : 0.05))
                        .overlay { Capsule().strokeBorder(.primary.opacity(0.12)) }
                }
            }
            .overlay { Capsule().fill(.white.opacity(hovered && prominent ? 0.06 : 0)).allowsHitTesting(false) }
            .contentShape(Capsule())
            .opacity(!enabled ? 0.5 : configuration.isPressed ? 0.82 : 1)
            .onHover { hovered = $0 }
    }
}
