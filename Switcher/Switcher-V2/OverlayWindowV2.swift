//
//  OverlayWindowV2.swift
//  Switcher
//
//  Created by Juan Pablo Pardal on 21/8/25.
//

import Foundation;
import SwiftUI;

class OverlayWindowV2: NSObject {
    
    private var panel: OverlayPanel?;
    private var searchField: String = ""
    
    private var model = RunningAppsViewModelV2()

    
    
    var isVisible: Bool {
        panel?.isVisible ?? false
    }
    
    func show() {
        if panel == nil {
            let contentView = PanelContentView(
                onAppSelected: { [weak self] in
                    self?.hide()
                },
                model: model
            )
         
            let panelWidth: CGFloat = 400
            let maxHeight: CGFloat = 600
            
            panel = OverlayPanel(
                contentRect: NSRect(x: 0, y: 0, width: panelWidth, height: maxHeight),
                styleMask: [.nonactivatingPanel, .titled],
                backing: .buffered,
                defer: false
            )
            
            (panel)?.runningAppsModel = model
            panel?.onAppSelected = { [weak self] in
                self?.hide()
            }
            
            panel?.searchText = searchField

            panel?.isOpaque = false
            panel?.backgroundColor = .clear
            panel?.titlebarAppearsTransparent = true
            panel?.level = .floating
            panel?.hasShadow = true
            panel?.acceptsMouseMovedEvents = true

            let visualEffectView = NSVisualEffectView(frame: panel!.contentView!.bounds)
            visualEffectView.autoresizingMask = [.width, .height]
            visualEffectView.material = .hudWindow
            visualEffectView.blendingMode = .behindWindow
            visualEffectView.state = .active
            visualEffectView.wantsLayer = true
            visualEffectView.layer?.cornerRadius = 12
            visualEffectView.layer?.masksToBounds = true

            let hostingView = NSHostingView(rootView: contentView)
            hostingView.frame = visualEffectView.bounds
            hostingView.autoresizingMask = [.width, .height]
            hostingView.wantsLayer = true
            hostingView.layer?.backgroundColor = NSColor.clear.cgColor

            visualEffectView.addSubview(hostingView)
            panel?.contentView = visualEffectView
        }
        
        if let panel = panel {
            panel.center()
            panel.makeFirstResponder(panel)
            panel.makeKeyAndOrderFront(nil)
            model.startMonitoring() 
        }
    }
    
    func hide() {
        model.stopMonitoring()
        panel?.orderOut(nil)
    }
    
}

