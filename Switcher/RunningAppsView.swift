import SwiftUI

struct RunningAppsView: View {
    
    @ObservedObject var searchModel: SearchModel
    @ObservedObject var model: RunningAppsViewModel
    
    var onAppSelected: (() -> Void)?  // avisa que seleccionó una app
    
    @State private var hoveredApp: NSRunningApplication?
    
    var filteredApps: [NSRunningApplication] {
        if searchModel.text.isEmpty {
            return model.runningApps
        } else {
            return model.runningApps.filter { app in
                (app.localizedName ?? "").localizedCaseInsensitiveContains(searchModel.text)
            }
        }
    }
    
    
    var body: some View {
        ScrollView {  // agrega scroll si hay muchas apps
            VStack(alignment: .leading, spacing: 8) {
                ForEach(filteredApps, id: \.self) { app in
                    HStack {
                        if let icon = app.icon {
                            Image(nsImage: icon)
                                .resizable()
                                .frame(width: 32, height: 32)
                                .cornerRadius(6)
                        }
                        Text(app.localizedName ?? "App sin nombre")
                            .font(.headline)
                            .foregroundColor(.primary)
                        Spacer()
                    }
                    .padding(6)
                    .background(
                        (hoveredApp == app || searchModel.selectedIndex == model.runningApps.firstIndex(of: app))
                            ? Color.blue.opacity(0.2)
                            : Color.clear
                    )
                    .cornerRadius(8)
                    .onHover { hovering in
                        hoveredApp = hovering ? app : nil
                    }
                    .onTapGesture {
                        DispatchQueue.main.async {
                            app.activate(options: [.activateAllWindows, .activateIgnoringOtherApps])
                        }
                        onAppSelected?()
                    }
                }
                
                if !searchModel.text.isEmpty {
                    Spacer(minLength: 0)
                }
            }
            .padding()
            .frame(minWidth: 300, minHeight: 400, alignment: .top)
        }
    }
}

