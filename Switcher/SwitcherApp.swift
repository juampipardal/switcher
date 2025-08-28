//
//  SwitcherApp.swift
//  Switcher
//
//  Created by Juan Pablo Pardal on 19/8/25.
//

import SwiftUI

@main
struct SwitcherApp: App {
    let hotKeyManager = HotKeyManagerV2()
    
    init() {
        hotKeyManager.registerHotKey()
    }
    
    var body: some Scene {
        Settings {} 
    }
}
