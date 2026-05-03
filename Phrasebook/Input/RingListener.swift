import AppKit
@preconcurrency import CoreGraphics
@preconcurrency import CoreFoundation

@MainActor
final class RingListener {
    static let shared = RingListener()

    fileprivate var eventTap: CFMachPort?
    fileprivate var runLoopSource: CFRunLoopSource?
    private(set) var isActive: Bool = false
    private(set) var consumeSystemKeys: Bool = false

    var mode: RingMode = .shutter

    var onAction: ((RingAction, Bool) -> Void)?
    var onTestKey: ((String) -> Void)?

    private var holdStartedAt: Date?
    private let longPressThreshold: TimeInterval = 0.25

    func start() {
        guard eventTap == nil else { return }
        let mask = (1 << CGEventType.keyDown.rawValue)
            | (1 << CGEventType.keyUp.rawValue)
            | (1 << CGEventType.flagsChanged.rawValue)
            | (1 << 14)
        let userInfo = Unmanaged.passUnretained(self).toOpaque()
        guard let tap = CGEvent.tapCreate(
            tap: .cgSessionEventTap,
            place: .headInsertEventTap,
            options: .defaultTap,
            eventsOfInterest: CGEventMask(mask),
            callback: ringTapCallback,
            userInfo: userInfo
        ) else {
            NSLog("Phrasebook: CGEvent.tapCreate failed. Accessibility permission likely missing.")
            return
        }
        let source = CFMachPortCreateRunLoopSource(kCFAllocatorDefault, tap, 0)
        CFRunLoopAddSource(CFRunLoopGetCurrent(), source, .commonModes)
        CGEvent.tapEnable(tap: tap, enable: true)
        self.eventTap = tap
        self.runLoopSource = source
        self.isActive = true
    }

    func stop() {
        if let tap = eventTap { CGEvent.tapEnable(tap: tap, enable: false) }
        if let source = runLoopSource {
            CFRunLoopRemoveSource(CFRunLoopGetCurrent(), source, .commonModes)
        }
        eventTap = nil
        runLoopSource = nil
        isActive = false
    }

    func setConsumeSystemKeys(_ value: Bool) {
        consumeSystemKeys = value
    }

    fileprivate func handleSystemDefinedEvent(_ event: CGEvent, type: CGEventType) -> Unmanaged<CGEvent>? {
        guard let nsEvent = NSEvent(cgEvent: event), nsEvent.type == .systemDefined, nsEvent.subtype.rawValue == 8 else {
            return Unmanaged.passUnretained(event)
        }
        let data1 = nsEvent.data1
        let keyCode = Int32((data1 & 0xFFFF0000) >> 16)
        let keyFlags = data1 & 0x0000FFFF
        let isKeyDown = ((keyFlags & 0xFF00) >> 8) == 0xA
        let action = KeyMapper.actionForSystemDefinedKey(keyCode: keyCode)
        onTestKey?("system key=\(keyCode) down=\(isKeyDown)")
        guard action != .ignore else { return Unmanaged.passUnretained(event) }
        if isKeyDown {
            if action == .confirm { holdStartedAt = Date() }
            onAction?(action, false)
        } else if action == .confirm, let started = holdStartedAt {
            let held = Date().timeIntervalSince(started)
            holdStartedAt = nil
            if held >= longPressThreshold {
                onAction?(.confirm, true)
            }
        }
        if consumeSystemKeys { return nil }
        return Unmanaged.passUnretained(event)
    }

    fileprivate func handleKeyEvent(_ event: CGEvent, type: CGEventType) -> Unmanaged<CGEvent>? {
        let keyCode = event.getIntegerValueField(.keyboardEventKeycode)
        let action = KeyMapper.actionForVirtualKey(keyCode, mode: mode)
        onTestKey?("virtual key=\(keyCode) down=\(type == .keyDown)")
        guard action != .ignore else { return Unmanaged.passUnretained(event) }
        if type == .keyDown {
            if action == .confirm { holdStartedAt = Date() }
            onAction?(action, false)
        } else if type == .keyUp, action == .confirm, let started = holdStartedAt {
            let held = Date().timeIntervalSince(started)
            holdStartedAt = nil
            if held >= longPressThreshold {
                onAction?(.confirm, true)
            }
        }
        if consumeSystemKeys { return nil }
        return Unmanaged.passUnretained(event)
    }
}

private func ringTapCallback(
    proxy: CGEventTapProxy,
    type: CGEventType,
    event: CGEvent,
    userInfo: UnsafeMutableRawPointer?
) -> Unmanaged<CGEvent>? {
    guard let userInfo else { return Unmanaged.passUnretained(event) }
    let listener = Unmanaged<RingListener>.fromOpaque(userInfo).takeUnretainedValue()
    if type.rawValue == 14 {
        return MainActor.assumeIsolated { listener.handleSystemDefinedEvent(event, type: type) }
    }
    if type == .keyDown || type == .keyUp {
        return MainActor.assumeIsolated { listener.handleKeyEvent(event, type: type) }
    }
    if type == .tapDisabledByTimeout || type == .tapDisabledByUserInput {
        if let tap = MainActor.assumeIsolated({ listener.eventTap }) {
            CGEvent.tapEnable(tap: tap, enable: true)
        }
    }
    return Unmanaged.passUnretained(event)
}
