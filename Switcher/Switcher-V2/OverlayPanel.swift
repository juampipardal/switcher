//
//  OverlayPanel.swift
//  Switcher
//
//  Created by Juan Pablo Pardal on 22/8/25.
//

import Foundation
import SwiftUI;


class OverlayPanel: NSPanel {
    
    weak var runningAppsModel: RunningAppsViewModelV2?
    var onAppSelected: (() -> Void)?
    @State var searchText: String = ""
    
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
    
    override func keyDown(with event: NSEvent) {
        super.keyDown(with: event)

        switch event.keyCode {
        case 126:
            runningAppsModel?.moveSelectionUp()
        case 125:
            runningAppsModel?.moveSelectionDown()
        case 36:
            if let app = runningAppsModel?.selectedApp {
                app.activate(options: [.activateAllWindows])
                onAppSelected?()
            }
        default:
            break
        }
    }

}
