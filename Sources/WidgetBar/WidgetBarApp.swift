import SwiftUI
import AppKit
import Combine

@main
struct WidgetBarApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.setActivationPolicy(.accessory) // Menu bar only (no Dock icon)
        app.run()
    }
}

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var popover: NSPopover!
    private var monitor: SystemMonitorManager!
    private var cancellables = Set<AnyCancellable>()
    private var eventMonitor: Any?

    func applicationDidFinishLaunching(_ notification: Notification) {
        monitor = SystemMonitorManager()

        // Create menu bar status item
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        if let button = statusItem.button {
            button.action = #selector(handleStatusBarClick(_:))
            button.target = self
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.imagePosition = .imageLeading
        }

        // Create popover hosting SwiftUI dashboard
        popover = NSPopover()
        popover.behavior = .transient
        popover.animates = true
        popover.contentViewController = NSHostingController(
            rootView: PopoverDashboardView(monitor: monitor)
        )

        // Update menu bar title whenever metrics or visibility preferences change
        monitor.objectWillChange
            .receive(on: RunLoop.main)
            .sink { [weak self] _ in
                DispatchQueue.main.async {
                    self?.updateStatusBarTitle()
                }
            }
            .store(in: &cancellables)

        updateStatusBarTitle()

        // Dismiss popover when clicking outside
        eventMonitor = NSEvent.addGlobalMonitorForEvents(matching: [.leftMouseDown, .rightMouseDown]) { [weak self] _ in
            Task { @MainActor [weak self] in
                if let popover = self?.popover, popover.isShown {
                    popover.performClose(nil)
                }
            }
        }
    }

    func applicationWillTerminate(_ notification: Notification) {
        if let eventMonitor {
            NSEvent.removeMonitor(eventMonitor)
        }
    }

    @objc private func handleStatusBarClick(_ sender: NSStatusBarButton) {
        guard let event = NSApp.currentEvent else {
            togglePopover(sender)
            return
        }

        if event.type == .rightMouseUp {
            showContextMenu()
        } else {
            togglePopover(sender)
        }
    }

    private func togglePopover(_ sender: NSStatusBarButton) {
        if popover.isShown {
            popover.performClose(sender)
        } else {
            monitor.refreshAll(includeStorage: true)
            popover.show(relativeTo: sender.bounds, of: sender, preferredEdge: .minY)
            popover.contentViewController?.view.window?.makeKey()
        }
    }

    private func showContextMenu() {
        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: "Refresh Sekarang", action: #selector(refreshNow), keyEquivalent: "r"))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Buka Activity Monitor", action: #selector(openActivityMonitor), keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        menu.addItem(NSMenuItem(title: "Keluar WidgetBar", action: #selector(quitApp), keyEquivalent: "q"))

        for item in menu.items {
            item.target = self
        }

        statusItem.menu = menu
        statusItem.button?.performClick(nil)
        statusItem.menu = nil
    }

    @objc private func refreshNow() {
        monitor.refreshAll(includeStorage: true)
    }

    @objc private func openActivityMonitor() {
        NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app"))
    }

    @objc private func quitApp() {
        NSApp.terminate(nil)
    }

    // MARK: - Crisp Native Menu Bar Rendering

    private func updateStatusBarTitle() {
        guard let button = statusItem.button else { return }

        let result = NSMutableAttributedString()
        let font = NSFont.monospacedDigitSystemFont(ofSize: 12, weight: .medium)
        let textAttrs: [NSAttributedString.Key: Any] = [
            .font: font,
            .baselineOffset: 0.5
        ]

        var hasAnySegment = false

        func appendSegment(symbol: String, text: String) {
            if hasAnySegment {
                result.append(NSAttributedString(string: "   ", attributes: textAttrs))
            }
            if let attachment = makeSymbolAttachment(symbolName: symbol) {
                result.append(NSAttributedString(attachment: attachment))
                result.append(NSAttributedString(string: " ", attributes: textAttrs))
            }
            result.append(NSAttributedString(string: text, attributes: textAttrs))
            hasAnySegment = true
        }

        if monitor.showTempInBar {
            let temp = monitor.thermal.primaryTemperature
            let label = temp > 0 ? String(format: "%.0f°", temp) : "--°"
            appendSegment(symbol: "thermometer.medium", text: label)
        }

        if monitor.showStorageInBar, let vol = monitor.primaryVolume {
            appendSegment(symbol: "internaldrive", text: Formatters.bytes(vol.availableBytes))
        }

        if monitor.showCPUInBar {
            appendSegment(symbol: "cpu", text: String(format: "%.0f%%", monitor.cpu.totalUsage))
        }

        if monitor.showRAMInBar {
            appendSegment(symbol: "memorychip", text: "\(monitor.memory.usedPercent)%")
        }

        if monitor.showNetworkInBar {
            let dl = Formatters.compactSpeed(monitor.network.downloadBytesPerSec)
            let ul = Formatters.compactSpeed(monitor.network.uploadBytesPerSec)
            appendSegment(symbol: "arrow.up.arrow.down", text: "\(dl)/\(ul)")
        }

        if monitor.showBatteryInBar, monitor.battery.isPresent {
            let sym = monitor.battery.isCharging ? "battery.100percent.bolt" : "battery.100percent"
            appendSegment(symbol: sym, text: "\(monitor.battery.percentage)%")
        }

        if !hasAnySegment {
            if let attachment = makeSymbolAttachment(symbolName: "gauge.with.dots.needle.67percent") {
                result.append(NSAttributedString(attachment: attachment))
            } else {
                result.append(NSAttributedString(string: "WidgetBar", attributes: textAttrs))
            }
        }

        button.attributedTitle = result
    }

    private func makeSymbolAttachment(symbolName: String) -> NSTextAttachment? {
        let config = NSImage.SymbolConfiguration(pointSize: 12.5, weight: .medium)
        guard let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: nil)?
            .withSymbolConfiguration(config) else {
            return nil
        }
        image.isTemplate = true

        let attachment = NSTextAttachment()
        attachment.image = image
        let size = image.size
        // Vertically center the SF Symbol relative to 12pt menu bar text
        attachment.bounds = CGRect(x: 0, y: -2.0, width: size.width, height: size.height)
        return attachment
    }
}
