// Oyster Button Helper: turns the Oyster button's F19 into a press of Claude's
// voice mode button, from any app.
//
// It lives in the menu bar, with no Dock icon. F19 is caught with a system
// hot key. Other apps that use F19 as a hot key may get it too. Pressing the
// button in Claude's window needs Accessibility permission (System Settings >
// Privacy & Security > Accessibility).
//
// Run with --list to print the buttons it can see in Claude's window and which
// one F19 would press, without pressing anything.
//
// Log: ~/Library/Logs/OysterButtonHelper.log

import AppKit
import ApplicationServices
import Carbon.HIToolbox
import ServiceManagement

// --- Settings ----------------------------------------------------------------
let claudeBundleID = "com.anthropic.claudefordesktop"
// Pressed to start voice mode (the button's accessibility label, exact match).
// The Code view and regular chats name it differently.
let startLabels = ["Talk to Claude", "Use voice mode"]
// Pressed to end voice mode, when no start button is showing. If ending doesn't
// work, run with --list during a voice call and add the button's name here.
let stopLabels = ["End call", "End voice mode", "Exit voice mode", "End conversation", "Hang up", "Stop voice mode"]
let hotKeyCode = UInt32(kVK_F19)
// -----------------------------------------------------------------------------

let logURL = FileManager.default.homeDirectoryForCurrentUser
    .appendingPathComponent("Library/Logs/OysterButtonHelper.log")

func log(_ message: String) {
    let line = "\(ISO8601DateFormatter().string(from: Date())) \(message)\n"
    if CommandLine.arguments.contains("--list") { print(message); return }
    if let handle = try? FileHandle(forWritingTo: logURL) {
        handle.seekToEndOfFile()
        handle.write(line.data(using: .utf8)!)
        try? handle.close()
    } else {
        try? line.data(using: .utf8)!.write(to: logURL)
    }
}

func attr(_ element: AXUIElement, _ name: String) -> AnyObject? {
    var value: AnyObject?
    AXUIElementCopyAttributeValue(element, name as CFString, &value)
    return value
}

func label(_ element: AXUIElement) -> String {
    for name in ["AXDescription", "AXTitle"] {
        if let text = attr(element, name) as? String, !text.isEmpty { return text }
    }
    return ""
}

// All buttons in one window, depth first. Claude's window is a web page, so the
// buttons sit deep in the tree.
func buttons(in element: AXUIElement, depth: Int = 0, into found: inout [AXUIElement]) {
    if depth > 60 || found.count > 2000 { return }
    if let role = attr(element, "AXRole") as? String,
       role == "AXButton" || role == "AXCheckBox" {
        found.append(element)
    }
    for child in attr(element, "AXChildren") as? [AXUIElement] ?? [] {
        buttons(in: child, depth: depth + 1, into: &found)
    }
}

func claudeApp() -> AXUIElement? {
    guard let app = NSRunningApplication.runningApplications(
        withBundleIdentifier: claudeBundleID).first else { return nil }
    let element = AXUIElementCreateApplication(app.processIdentifier)
    // Claude is built on Electron, which only shows its web content to
    // accessibility tools once asked to.
    AXUIElementSetAttributeValue(element, "AXManualAccessibility" as CFString, kCFBooleanTrue)
    return element
}

// Claude's windows, the one in front first.
func claudeWindows(_ app: AXUIElement) -> [AXUIElement] {
    var windows = attr(app, "AXWindows") as? [AXUIElement] ?? []
    if let main = attr(app, "AXMainWindow") {
        let mainWindow = main as! AXUIElement
        windows.removeAll { CFEqual($0, mainWindow) }
        windows.insert(mainWindow, at: 0)
    }
    return windows
}

// The button F19 should press: a start button if one shows, else a stop button.
func findVoiceButton(_ app: AXUIElement) -> (AXUIElement, String)? {
    for labels in [startLabels, stopLabels] {
        for window in claudeWindows(app) {
            var found: [AXUIElement] = []
            buttons(in: window, into: &found)
            if let match = found.first(where: { labels.contains(label($0)) }) {
                return (match, label(match))
            }
        }
    }
    return nil
}

func pressVoiceButton() {
    guard AXIsProcessTrusted() else {
        log("No Accessibility permission: add Oyster Button Helper in System Settings > Privacy & Security > Accessibility")
        NSSound.beep()
        return
    }
    guard let app = claudeApp() else {
        log("F19: Claude isn't running")
        NSSound.beep()
        return
    }
    var target = findVoiceButton(app)
    // The first time, Electron needs a moment to build its accessibility tree:
    // keep looking for up to 3 seconds.
    let giveUp = Date().addingTimeInterval(3)
    while target == nil && Date() < giveUp {
        Thread.sleep(forTimeInterval: 0.25)
        target = findVoiceButton(app)
    }
    guard let (button, name) = target else {
        var found: [AXUIElement] = []
        for window in claudeWindows(app) { buttons(in: window, into: &found) }
        let names = Set(found.map(label).filter { !$0.isEmpty }).sorted()
        log("F19: no voice button found. Buttons showing: \(names.joined(separator: ", "))")
        NSSound.beep()
        return
    }
    let result = AXUIElementPerformAction(button, kAXPressAction as CFString)
    log("F19: pressed \"\(name)\"" + (result == .success ? "" : " (failed: \(result.rawValue))"))
}

// --- --list: show what F19 would press, then quit ------------------------------
if CommandLine.arguments.contains("--list") {
    print("Accessibility permission:", AXIsProcessTrusted() ? "yes" : "no")
    guard let app = claudeApp() else { print("Claude isn't running"); exit(1) }
    Thread.sleep(forTimeInterval: 1)
    var found: [AXUIElement] = []
    for window in claudeWindows(app) { buttons(in: window, into: &found) }
    print("Buttons:", Set(found.map(label).filter { !$0.isEmpty }).sorted().joined(separator: ", "))
    if let (_, name) = findVoiceButton(app) {
        print("F19 would press: \"\(name)\"")
    } else {
        print("F19 would press: nothing (no voice button found)")
    }
    exit(0)
}

// --- Normal run: wait for F19 ----------------------------------------------------
NSApplication.shared.setActivationPolicy(.accessory)  // no Dock icon

// Two copies would both press the button: one starting voice mode, the other
// ending it.
if let bundleID = Bundle.main.bundleIdentifier,
   NSRunningApplication.runningApplications(withBundleIdentifier: bundleID)
       .contains(where: { $0.processIdentifier != getpid() }) {
    log("Another copy is already running: quitting this one")
    exit(0)
}

// Ask once for Accessibility permission (macOS shows its own prompt).
let options = [kAXTrustedCheckOptionPrompt.takeUnretainedValue() as String: true] as CFDictionary
if !AXIsProcessTrustedWithOptions(options) {
    log("Waiting for Accessibility permission")
}

var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard),
                              eventKind: UInt32(kEventHotKeyPressed))
// A held key repeats: presses this close together count as one.
var lastPress = Date.distantPast
InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
    if Date().timeIntervalSince(lastPress) < 0.8 { lastPress = Date(); return noErr }
    lastPress = Date()
    // Run after the hot key handler returns, so a slow search never delays keys.
    DispatchQueue.main.async { pressVoiceButton() }
    return noErr
}, 1, &eventType, nil, nil)

var hotKeyRef: EventHotKeyRef?
let hotKeyID = EventHotKeyID(signature: OSType(0x4F595354), id: 1)  // "OYST"
let status = RegisterEventHotKey(hotKeyCode, 0, hotKeyID, GetApplicationEventTarget(), 0, &hotKeyRef)
if status != noErr {
    log("Couldn't take F19 (error \(status)): is another app using it?")
    exit(1)
}

// The menu bar icon. The menu is rebuilt each time it opens, so it's up to date.
final class HelperMenu: NSObject, NSMenuDelegate {
    private let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)

    override init() {
        super.init()
        item.button?.image = NSImage(systemSymbolName: "mic.circle",
                                     accessibilityDescription: "Oyster Button Helper")
        let menu = NSMenu()
        menu.delegate = self
        item.menu = menu
    }

    func menuNeedsUpdate(_ menu: NSMenu) {
        menu.removeAllItems()
        if AXIsProcessTrusted() {
            menu.addItem(withTitle: "Ready: waiting for F19", action: nil, keyEquivalent: "")
        } else {
            menu.addItem(withTitle: "Needs Accessibility access", action: nil, keyEquivalent: "")
            add("Open Accessibility Settings…", #selector(openSettings), to: menu)
        }
        menu.addItem(.separator())
        add("Start at Login", #selector(toggleLogin), to: menu).state =
            SMAppService.mainApp.status == .enabled ? .on : .off
        add("Show Log", #selector(showLog), to: menu)
        menu.addItem(.separator())
        add("Quit Oyster Button Helper", #selector(quit), to: menu)
    }

    @discardableResult
    private func add(_ title: String, _ action: Selector, to menu: NSMenu) -> NSMenuItem {
        let entry = menu.addItem(withTitle: title, action: action, keyEquivalent: "")
        entry.target = self
        return entry
    }

    @objc private func openSettings() {
        NSWorkspace.shared.open(URL(string:
            "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!)
    }

    @objc private func toggleLogin() {
        do {
            if SMAppService.mainApp.status == .enabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
        } catch {
            log("Couldn't change Start at Login: \(error.localizedDescription)")
            SMAppService.openSystemSettingsLoginItems()
        }
    }

    @objc private func showLog() { NSWorkspace.shared.open(logURL) }
    @objc private func quit() { NSApplication.shared.terminate(nil) }
}

let helperMenu = HelperMenu()
log("Started: waiting for F19")
NSApplication.shared.run()
