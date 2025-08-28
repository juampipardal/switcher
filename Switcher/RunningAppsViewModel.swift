//
//  RunningAppsViewModel.swift
//  Switcher
//
//  Created by Juan Pablo Pardal on 21/8/25.
//

import Foundation
import SwiftUI

class RunningAppsViewModel: ObservableObject {
    @Published var searchText: String = ""
    
    // NUEVO: Exponemos la lista completa y ordenada de apps.
    // La vista puede usar esta propiedad directamente.
    @Published var runningApps: [NSRunningApplication] = []
    
    private var lastUsed: [pid_t: Date] = [:]
    private var observers: [NSObjectProtocol] = []
    
    init() {
        // La lógica de inicialización y observadores sigue igual...
        let initialApps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }
        for app in initialApps {
            lastUsed[app.processIdentifier] = app.launchDate ?? .distantPast
        }
        
        if let activeApp = NSWorkspace.shared.frontmostApplication {
            lastUsed[activeApp.processIdentifier] = Date()
        }
        
        let notificationCenter = NSWorkspace.shared.notificationCenter
        
        // --- Observadores ---
        let activationObserver = notificationCenter.addObserver(forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main) { [weak self] notification in
            guard let self = self, let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
            self.lastUsed[app.processIdentifier] = Date()
            self.updateRunningApps() // Actualiza la lista
        }
        
        let launchObserver = notificationCenter.addObserver(forName: NSWorkspace.didLaunchApplicationNotification, object: nil, queue: .main) { [weak self] _ in
            self?.updateRunningApps() // Actualiza la lista
        }
        
        let terminateObserver = notificationCenter.addObserver(forName: NSWorkspace.didTerminateApplicationNotification, object: nil, queue: .main) { [weak self] notification in
            guard let self = self, let app = notification.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication else { return }
            self.lastUsed.removeValue(forKey: app.processIdentifier)
            self.updateRunningApps() // Actualiza la lista
        }
        
        observers = [activationObserver, launchObserver, terminateObserver]
        
        // Llamada inicial para poblar la lista por primera vez.
        updateRunningApps()
    }
    
    deinit {
        for observer in observers {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
    }
    

    // NUEVO: Una función privada para centralizar la actualización.
    private func updateRunningApps() {
        let currentApps = NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular && !$0.isTerminated
        }
        
        // Ordenamos usando la misma lógica de antes.
        self.runningApps = currentApps.sorted { a, b in
            let dateA = lastUsed[a.processIdentifier] ?? a.launchDate ?? .distantPast
            let dateB = lastUsed[b.processIdentifier] ?? b.launchDate ?? .distantPast
            return dateA > dateB
        }
    }
}
