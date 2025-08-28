import Cocoa
import SwiftUI

// MARK: - Helpers

extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

class KeyablePanel: NSPanel {
    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { true }
}

class SearchModel: ObservableObject {
    @Published var text: String = ""
    @Published var selectedIndex: Int = 0
}


class KeyableSearchField: NSSearchField {
    var onKeyDown: ((NSEvent) -> Bool)? // devuelve true si se manejó
    
    override func keyDown(with event: NSEvent) {
        if onKeyDown?(event) == true {
            return
        }
        super.keyDown(with: event)
    }
}

class OverlayWindow: NSObject {
    private var panel: KeyablePanel?
    private var searchField: KeyableSearchField?
    
    private var searchModel = SearchModel()
    private var model = RunningAppsViewModel()
    private var runningAppsView: RunningAppsView?
    private var keyMonitor: Any?
    
    var isVisible: Bool {
        panel?.isVisible ?? false
    }
    
    func show() {
        if panel == nil {
            let contentView = RunningAppsView(
                searchModel: searchModel,
                model: model, // ⚠️ pasamos el view model desde afuera
                onAppSelected: { [weak self] in
                    self?.hide()
                }
            )
            
            runningAppsView = contentView
            let hosting = NSHostingController(rootView: contentView)
            
            let panelWidth: CGFloat = 400
            let maxHeight: CGFloat = 600
            
            panel = KeyablePanel(
                contentRect: NSRect(x: 0, y: 0, width: panelWidth, height: maxHeight),
                styleMask: [.nonactivatingPanel],
                backing: .buffered,
                defer: false
            )
            
            panel?.hasShadow = true
            panel?.hidesOnDeactivate = false
            panel?.isFloatingPanel = true
            panel?.level = .statusBar
            panel?.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary]
            
            searchField = KeyableSearchField(frame: NSRect(x: 0, y: 0, width: panelWidth, height: 30))
            searchField?.placeholderString = "Buscar app..."
            searchField?.onKeyDown = { [weak self] event in
                guard let self = self else { return false }
                self.handleKeyEvent(event)
                if [125, 126, 36].contains(event.keyCode) { return false }
                return true
            }
            
            NotificationCenter.default.addObserver(
                self,
                selector: #selector(searchFieldTextChanged(_:)),
                name: NSSearchField.textDidChangeNotification,
                object: searchField
            )
            
            let scrollView = NSScrollView(frame: NSRect(x: 0, y: 0, width: panelWidth, height: maxHeight - 30))
            scrollView.hasVerticalScroller = true
            scrollView.hasHorizontalScroller = false
            scrollView.autoresizingMask = [.width, .height]
            
            hosting.view.frame = NSRect(
                origin: .zero,
                size: NSSize(width: panelWidth, height: hosting.view.fittingSize.height)
            )
            scrollView.documentView = hosting.view
            
            let stackView = NSStackView(views: [searchField!, scrollView])
            stackView.orientation = .vertical
            stackView.alignment = .leading
            stackView.translatesAutoresizingMaskIntoConstraints = false
            stackView.spacing = 5
            
            panel?.contentView?.addSubview(stackView)
            
            NSLayoutConstraint.activate([
                stackView.leadingAnchor.constraint(equalTo: panel!.contentView!.leadingAnchor),
                stackView.trailingAnchor.constraint(equalTo: panel!.contentView!.trailingAnchor),
                stackView.topAnchor.constraint(equalTo: panel!.contentView!.topAnchor),
                stackView.bottomAnchor.constraint(equalTo: panel!.contentView!.bottomAnchor)
            ])
        }
        
        if let panel = panel {
            panel.center()
            panel.makeKeyAndOrderFront(nil)
            panel.makeFirstResponder(searchField)
        }
        
        keyMonitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { [weak self] event in
            return self?.handleKeyEvent(event) ?? event
        }
    }
    
    private func handleKeyEvent(_ event: NSEvent) -> NSEvent? {
        let apps = model.runningApps // ⚠️ usamos el view model creado en OverlayWindow
        switch event.keyCode {
        case 125: // ↓
            if !apps.isEmpty {
                searchModel.selectedIndex = (searchModel.selectedIndex + 1) % apps.count
                return nil
            }
        case 126: // ↑
            if !apps.isEmpty {
                searchModel.selectedIndex = (searchModel.selectedIndex - 1 + apps.count) % apps.count
                return nil
            }
        case 36: // ⏎
            if let app = apps[safe: searchModel.selectedIndex] {
                app.activate(options: [.activateAllWindows, .activateIgnoringOtherApps])
                hide()
                return nil
            }
        default:
            break
        }
        return event
    }
    
    @objc private func searchFieldTextChanged(_ notification: Notification) {
        guard let field = notification.object as? NSSearchField else { return }
        self.searchModel.text = field.stringValue
        self.searchModel.selectedIndex = 0
    }
    
    func hide() {
        panel?.orderOut(nil)
        if let monitor = keyMonitor {
            NSEvent.removeMonitor(monitor)
            keyMonitor = nil
        }
    }
}

