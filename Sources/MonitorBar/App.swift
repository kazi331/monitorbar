import AppKit
import SwiftUI
import Combine

@main
struct MonitorBarApp {
    @MainActor static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory)
        withExtendedLifetime(delegate) { app.run() }
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var item: NSStatusItem!
    private let popover = NSPopover()
    private let model = MonitorModel()
    private var subscriptions = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            button.image = NSImage(systemSymbolName: "sun.max", accessibilityDescription: "Monitor brightness")
            button.target = self
            button.action = #selector(toggle)
        }
        popover.behavior = .transient
        let host = NSHostingController(rootView: MonitorPanel(model: model))
        host.sizingOptions = [.preferredContentSize]
        popover.contentViewController = host
        popover.contentSize = NSSize(width: 280, height: 90)
        // Resize to content as displays or status messages change.
        model.objectWillChange.sink { [weak self] _ in
            DispatchQueue.main.async { [weak self] in self?.resizePopover() }
        }.store(in: &subscriptions)
        // Load displays at launch so the first open already has its slider.
        model.refresh()
    }

    private func resizePopover() {
        let count = model.displays.count
        let rows = max(1, count)
        let status: CGFloat = model.message == nil ? 0 : 32
        popover.contentSize = NSSize(width: 280, height: min(480, CGFloat(rows) * 62 + 52 + status))
        removeShadow()
    }

    // The dark rim is part of the window shadow, so turn the shadow off.
    private func removeShadow() {
        guard let window = popover.contentViewController?.view.window else { return }
        window.hasShadow = false
        window.invalidateShadow()
    }

    @objc private func toggle() {
        guard let button = item.button else { return }
        if popover.isShown { popover.performClose(nil) }
        else {
            model.refresh()
            resizePopover()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            // Keep AppKit from auto-focusing (and outlining) a control on open.
            popover.contentViewController?.view.window?.makeFirstResponder(nil)
            removeShadow()
        }
    }
}

struct MonitorPanel: View {
    @ObservedObject var model: MonitorModel
    @Environment(\.colorScheme) private var colorScheme
    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Label("Display", systemImage: "display").font(.headline)
                Spacer()
            }
            ForEach(model.displays) { display in
                VStack(alignment: .leading, spacing: 3) {
                    Text(display.name).font(.subheadline).lineLimit(1)
                    if display.maximum > 0 {
                        HStack(spacing: 5) {
                            Image(systemName: "sun.min").font(.system(size: 11))
                            // System slider: macOS supplies the Liquid Glass knob.
                            Slider(value: Binding(
                                get: { model.value(for: display.id) },
                                set: { model.change(display.id, to: $0) }
                            ), in: 0...100)
                            .labelsHidden()
                            .tint(colorScheme == .dark ? Color.white : Color.accentColor)
                            .accessibilityLabel("Monitor brightness")
                            .frame(height: 22)
                            Image(systemName: "sun.max.fill").font(.system(size: 13))
                        }.foregroundStyle(.secondary)
                    } else {
                        Text("DDC unavailable").font(.caption).foregroundStyle(.secondary)
                    }
                }
            }
            if let message = model.message {
                Text(message).font(.caption).foregroundStyle(.secondary).lineLimit(2)
            }
            Divider()
            HStack {
                Text("MonitorBar").font(.caption).foregroundStyle(.secondary)
                Spacer()
                Button("Quit") { NSApp.terminate(nil) }.buttonStyle(.plain).font(.caption)
                    .focusable(false)
            }
        }
        .padding(12)
        .frame(width: 280, alignment: .leading)
        .fixedSize(horizontal: false, vertical: true)
        .focusEffectDisabled()
    }
}
