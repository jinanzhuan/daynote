import Carbon.HIToolbox
import Foundation

/// 全局快捷键（Carbon RegisterEventHotKey），用于在任意应用里快速唤起便签添加任务。
/// 回调由 Carbon 主事件目标派发，固定在主线程执行。
@MainActor
final class GlobalHotKey {
    /// 默认 ⌃⌥Space。
    static let defaultKeyCode: UInt32 = UInt32(kVK_Space)
    static let defaultModifiers: UInt32 = UInt32(controlKey | optionKey)

    private var hotKeyRef: EventHotKeyRef?
    private var eventHandlerRef: EventHandlerRef?
    private var onKeyDown: (() -> Void)?
    private(set) var isRegistered = false

    /// 注册失败返回 false（例如快捷键被其他应用占用）。
    @discardableResult
    func register(onKeyDown: @escaping () -> Void) -> Bool {
        unregister()
        self.onKeyDown = onKeyDown

        var eventType = EventTypeSpec(
            eventClass: OSType(kEventClassKeyboard),
            eventKind: UInt32(kEventHotKeyPressed)
        )
        let userData = Unmanaged.passUnretained(self).toOpaque()
        let installStatus = InstallEventHandler(
            GetApplicationEventTarget(),
            { _, event, userData in
                guard let userData, let event else { return noErr }
                let hotKey = Unmanaged<GlobalHotKey>.fromOpaque(userData).takeUnretainedValue()
                MainActor.assumeIsolated {
                    hotKey.onKeyDown?()
                }
                return noErr
            },
            1,
            &eventType,
            userData,
            &eventHandlerRef
        )
        guard installStatus == noErr else { return false }

        var hotKeyID = EventHotKeyID(signature: OSType(0x544E5445), id: 1)  // "TNTE"
        var ref: EventHotKeyRef?
        let registerStatus = RegisterEventHotKey(
            Self.defaultKeyCode,
            Self.defaultModifiers,
            hotKeyID,
            GetApplicationEventTarget(),
            0,
            &ref
        )
        guard registerStatus == noErr else {
            RemoveEventHandler(eventHandlerRef)
            eventHandlerRef = nil
            return false
        }
        hotKeyRef = ref
        isRegistered = true
        return true
    }

    func unregister() {
        if let hotKeyRef {
            UnregisterEventHotKey(hotKeyRef)
            self.hotKeyRef = nil
        }
        if let eventHandlerRef {
            RemoveEventHandler(eventHandlerRef)
            self.eventHandlerRef = nil
        }
        isRegistered = false
    }
}
