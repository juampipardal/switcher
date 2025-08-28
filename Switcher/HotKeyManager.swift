//
//  HotKeyManager.swift
//  Switcher
//
//  Created by Juan Pablo Pardal on 19/8/25.
//


import Carbon
import Cocoa

class HotKeyManager {
    private var hotKeyRef: EventHotKeyRef?
    private var overlay = OverlayWindow()
    
    func registerHotKey() {
        let hotKeyID = EventHotKeyID(signature: OSType(32), id: 1)
        
        // Control + Option + Tab
        let modifiers: Int = optionKey
        let keyCode: UInt32 = 48 // Tab key
        
        RegisterEventHotKey(keyCode, UInt32(modifiers), hotKeyID, GetApplicationEventTarget(), 0, &hotKeyRef)
        
        var eventType = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        
        InstallEventHandler(
            GetApplicationEventTarget(),
            HotKeyManager.hotKeyHandler,
            1,
            &eventType,
            UnsafeMutableRawPointer(Unmanaged.passUnretained(self).toOpaque()),
            nil
        )
    }
    
    private func toggleOverlay() {
        if overlay.isVisible {
            overlay.hide()
        } else {
            overlay.show()
        }
    }
    
    // Función C-compatible
    private static let hotKeyHandler: EventHandlerUPP = { (nextHandler, event, userData) -> OSStatus in
        let manager = Unmanaged<HotKeyManager>.fromOpaque(userData!).takeUnretainedValue()
        
        var hkCom = EventHotKeyID()
        GetEventParameter(event,
                          EventParamName(kEventParamDirectObject),
                          EventParamType(typeEventHotKeyID),
                          nil,
                          MemoryLayout<EventHotKeyID>.size,
                          nil,
                          &hkCom)
        
        if hkCom.id == 1 {
            manager.toggleOverlay()
        }
        
        return noErr
    }
}
