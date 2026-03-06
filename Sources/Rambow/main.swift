import AppKit

// MARK: - Helpers

func formatBytes(_ bytes: UInt64) -> String {
    let gb = Double(bytes) / (1024.0 * 1024.0 * 1024.0)
    if gb >= 1.0 {
        return String(format: "%.1f GB", gb)
    }
    let mb = Double(bytes) / (1024.0 * 1024.0)
    if mb >= 1.0 {
        return String(format: "%.0f MB", mb)
    }
    return "0 bytes"
}

func formatNumber(_ value: UInt64) -> String {
    let formatter = NumberFormatter()
    formatter.numberStyle = .decimal
    return formatter.string(from: NSNumber(value: value)) ?? "\(value)"
}

func makeCircleImage(for status: MemoryStatus) -> NSImage {
    let diameter: CGFloat = 10
    let image = NSImage(size: NSSize(width: diameter, height: diameter), flipped: false) { rect in
        let color: NSColor
        switch status {
        case .green:  color = .systemGreen
        case .yellow: color = .systemYellow
        case .red:    color = .systemRed
        }
        color.setFill()
        NSBezierPath(ovalIn: rect).fill()
        return true
    }
    image.isTemplate = false
    return image
}

func statusColor(_ status: MemoryStatus) -> NSColor {
    switch status {
    case .green:  return .systemGreen
    case .yellow: return .systemOrange
    case .red:    return .systemRed
    }
}

let monoFont = NSFont.monospacedSystemFont(ofSize: 12, weight: .regular)

func makeRow(_ label: String, _ value: String) -> NSAttributedString {
    let padded = label.padding(toLength: 13, withPad: " ", startingAt: 0)
    return NSAttributedString(
        string: "  \(padded) \(value)",
        attributes: [.font: monoFont]
    )
}

// MARK: - App Delegate

class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var timer: Timer?

    // Menu items we update in place
    private var headerItem: NSMenuItem!
    private var statusLabelItem: NSMenuItem!
    private var formulaItem: NSMenuItem!
    private var advancedItem: NSMenuItem!
    private var advancedMenu: NSMenu!
    private var freeItem: NSMenuItem!
    private var reclaimableItem: NSMenuItem!
    private var activeItem: NSMenuItem!
    private var wiredItem: NSMenuItem!
    private var compressedItem: NSMenuItem!
    private var swapItem: NSMenuItem!
    private var pageoutsItem: NSMenuItem!

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)

        let menu = NSMenu()

        headerItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        headerItem.isEnabled = false
        menu.addItem(headerItem)

        statusLabelItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        statusLabelItem.isEnabled = false
        menu.addItem(statusLabelItem)

        menu.addItem(.separator())

        formulaItem = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        formulaItem.isEnabled = false
        menu.addItem(formulaItem)

        menu.addItem(.separator())

        // Advanced submenu
        advancedMenu = NSMenu()
        freeItem = infoItem()
        reclaimableItem = infoItem()
        activeItem = infoItem()
        wiredItem = infoItem()
        compressedItem = infoItem()
        for item in [freeItem!, reclaimableItem!, activeItem!, wiredItem!, compressedItem!] {
            advancedMenu.addItem(item)
        }
        advancedMenu.addItem(.separator())
        swapItem = infoItem()
        pageoutsItem = infoItem()
        advancedMenu.addItem(swapItem)
        advancedMenu.addItem(pageoutsItem)

        advancedItem = NSMenuItem(title: "Advanced", action: nil, keyEquivalent: "")
        advancedItem.submenu = advancedMenu
        menu.addItem(advancedItem)

        menu.addItem(.separator())
        menu.addItem(NSMenuItem(title: "Quit Rambow", action: #selector(NSApplication.terminate(_:)), keyEquivalent: "q"))

        statusItem.menu = menu

        update()
        timer = Timer.scheduledTimer(withTimeInterval: 3.0, repeats: true) { [weak self] _ in
            self?.update()
        }
    }

    private func infoItem() -> NSMenuItem {
        let item = NSMenuItem(title: "", action: nil, keyEquivalent: "")
        item.isEnabled = false
        return item
    }

    private func update() {
        let stats = MemoryStats.current()

        // Menu bar button: colored dot + available GB
        if let button = statusItem.button {
            button.image = makeCircleImage(for: stats.status)
            button.imagePosition = .imageLeading
            button.title = " \(formatBytes(stats.available))"
        }

        // Header
        headerItem.attributedTitle = NSAttributedString(
            string: "\(formatBytes(stats.available)) of \(formatBytes(stats.total)) Available",
            attributes: [.font: NSFont.menuBarFont(ofSize: 13)]
        )

        // Status label with color
        statusLabelItem.attributedTitle = NSAttributedString(
            string: stats.status.label,
            attributes: [
                .font: NSFont.menuBarFont(ofSize: 12),
                .foregroundColor: statusColor(stats.status),
            ]
        )

        // Formula: show the user how available is calculated
        let pageKB = vm_page_size / 1024
        let freePages = stats.free / UInt64(vm_page_size)
        let inactivePages = stats.inactive / UInt64(vm_page_size)
        formulaItem.attributedTitle = NSAttributedString(
            string: "(\(formatNumber(freePages)) free + \(formatNumber(inactivePages)) inactive) x \(pageKB)KB = \(formatBytes(stats.available))",
            attributes: [.font: monoFont]
        )

        // Advanced breakdown
        freeItem.attributedTitle = makeRow("Free", formatBytes(stats.free))
        reclaimableItem.attributedTitle = makeRow("Reclaimable", formatBytes(stats.inactive))
        activeItem.attributedTitle = makeRow("Active", formatBytes(stats.active))
        wiredItem.attributedTitle = makeRow("Wired", formatBytes(stats.wired))
        compressedItem.attributedTitle = makeRow("Compressed", formatBytes(stats.compressed))

        // Swap / paging
        swapItem.attributedTitle = makeRow("Swap Used", formatBytes(stats.swapUsed))
        pageoutsItem.attributedTitle = makeRow("Pageouts", formatNumber(stats.pageouts))
    }
}

// MARK: - Entry Point

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = AppDelegate()
app.delegate = delegate
app.run()
