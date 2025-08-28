//
//  RunningAppsViewModel.swift
//  Switcher
//
//  Created by Juan Pablo Pardal on 21/8/25.
//

import Foundation
import SwiftUI
import Darwin

struct InstalledApp: Identifiable, Equatable {
    let id = UUID()
    let name: String
    let bundleIdentifier: String
    let path: String
    
    var icon: NSImage {
        return NSWorkspace.shared.icon(forFile: path)
    }
}

class RunningAppsViewModelV2: ObservableObject {
    
    @Published var searchField: String = ""

    @Published var runningApps: [NSRunningApplication] = []
    @Published var selectedApp: NSRunningApplication? = nil
    
    @Published var selectedInstalledApp: InstalledApp? = nil
    @Published var installedApps: [InstalledApp]
    var filteredInstalledApps: [InstalledApp] {
        if searchField.isEmpty {
            return installedApps
        }
        return installedApps.filter {
            $0.name.localizedCaseInsensitiveContains(searchField)
        }
    }
    
    
    @Published var appStats: [pid_t: ProcessStats] = [:]
    private var timer: Timer?

    private var lastUsed: [pid_t: Date] = [:]
    private var observers: [NSObjectProtocol] = []
    
    init() {
        self.installedApps = RunningAppsViewModelV2.listInstalledApps()

        let initialApps = NSWorkspace.shared.runningApplications.filter { $0.activationPolicy == .regular }
        for app in initialApps {
            lastUsed[app.processIdentifier] = app.launchDate ?? .distantPast
        }
        
        if let activeApp = NSWorkspace.shared.frontmostApplication {
            lastUsed[activeApp.processIdentifier] = Date()
        }
        
        let notificationCenter = NSWorkspace.shared.notificationCenter
        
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
        updateRunningApps()
    }
    
    deinit {
        for observer in observers {
            NSWorkspace.shared.notificationCenter.removeObserver(observer)
        }
    }
    

    private func updateRunningApps() {
        var currentApps = NSWorkspace.shared.runningApplications.filter {
            $0.activationPolicy == .regular && !$0.isTerminated
        }
        
        if (!searchField.isEmpty) {
            currentApps = currentApps.filter { app in
                (app.localizedName ?? "").localizedCaseInsensitiveContains(searchField)
            }
        }
        
        self.runningApps = currentApps.sorted { a, b in
            let dateA = lastUsed[a.processIdentifier] ?? a.launchDate ?? .distantPast
            let dateB = lastUsed[b.processIdentifier] ?? b.launchDate ?? .distantPast
            return dateA > dateB
        }
    }
    
    func onNewInputValue() {
        updateRunningApps()
    }
    
    
    
    func moveSelectionUp() {
        if (runningApps.isEmpty) { return }
        
        if let current = selectedApp,
           let index = runningApps.firstIndex(of: current),
           index > 0 {
            selectedApp = runningApps[index - 1]
        } else {
            selectedApp = runningApps.last
        }
    }
    
    func moveSelectionDown() {
        if (runningApps.isEmpty) { return }
        
        if let current = selectedApp,
           let index = runningApps.firstIndex(of: current),
           index < runningApps.count - 1 {
            selectedApp = runningApps[index + 1]
        } else {
            selectedApp = runningApps.first
        }
    }
    
    func startMonitoring() {
        stopMonitoring()
        timer = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            self?.updateAppStats()
        }
    }
    
    func stopMonitoring() {
        timer?.invalidate()
        timer = nil
    }
        
    func updateAppStats() {
        var newStats: [pid_t: ProcessStats] = [:]

        for app in runningApps {
            let pid = app.processIdentifier
            var cpu: Double = 0
            var mem: UInt64 = 0
            var read: UInt64 = 0
            var write: UInt64 = 0

            if let (c, m) = getCPUAndMemoryUsage(pid: pid) {
                cpu = c
                mem = m
            }
            if let (r, w) = getIOUsage(pid: pid) {
                read = r
                write = w
            }

            newStats[pid] = ProcessStats(pid: pid, cpuUsage: cpu, memory: mem, diskRead: read, diskWrite: write)
        }

        DispatchQueue.main.async {
            self.appStats = newStats
        }
    }
    
    static func listInstalledApps() -> [InstalledApp] {
        var apps: [InstalledApp] = []
        
        let fileManager = FileManager.default
        let applicationDirs = [
            "/Applications",
            NSHomeDirectory() + "/Applications"
        ]
        
        for dir in applicationDirs {
            guard let enumerator = fileManager.enumerator(atPath: dir) else { continue }
            
            for case let element as String in enumerator {
                if element.hasSuffix(".app") {
                    let appPath = dir + "/" + element
                    let infoPlistPath = appPath + "/Contents/Info.plist"
                    
                    if let plist = NSDictionary(contentsOfFile: infoPlistPath),
                       let bundleID = plist["CFBundleIdentifier"] as? String {
                        
                        let appName =	 plist["CFBundleName"] as? String ??
                                      plist["CFBundleDisplayName"] as? String ??
                                      (appPath as NSString).lastPathComponent.replacingOccurrences(of: ".app", with: "")
                        
                        let app = InstalledApp(name: appName,
                                               bundleIdentifier: bundleID,
                                               path: appPath)
                        apps.append(app)
                    }
                    
                    // No seguir entrando en subdirectorios dentro del .app
                    enumerator.skipDescendants()
                }
            }
        }
        
        return apps.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
    }
}

