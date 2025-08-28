//
//  RunningAppsViewV2.swift
//  Switcher
//
//  Created by Juan Pablo Pardal on 21/8/25.
//

import Foundation
import SwiftUI

struct RunningAppsViewV2: View {
        
    var onAppSelected: (() -> Void)?
    @ObservedObject var model: RunningAppsViewModelV2
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 6) {
                Text("Running Apps")
                    .font(.title2)
                    .fontWeight(.bold)
                    .foregroundColor(.primary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.vertical, 14)   // un poco más alto
                    .padding(.horizontal, 16)

                ForEach(model.runningApps, id: \.self) { app in
                    HStack {
                        if let icon = app.icon {
                            Image(nsImage: icon)
                                .resizable()
                                .frame(width: 32, height: 32)
                                .cornerRadius(6)
                        }
                        Text(app.localizedName ?? "No name")
                            .font(.headline)
                            .foregroundColor(.primary)
                        Spacer()
                        if let stats = model.appStats[app.processIdentifier] {
                            Text(String(format: "CPU: %.1f%% | RAM: %.1f MB | R: %.1f MB | W: %.1f MB",
                                        stats.cpuUsage,
                                        Double(stats.memory) / 1_048_576,
                                        Double(stats.diskRead) / 1_048_576,
                                        Double(stats.diskWrite) / 1_048_576))
                                .font(.caption)
                                .foregroundColor(.gray)
                        }
                        Spacer()
                        Button(action: {
                            let result = app.terminate()
                            print("Force terminate result: \(result)")
                        }) {
                            Image(systemName: "xmark.circle")
                                .foregroundColor(.orange)
                        }
                        .buttonStyle(BorderlessButtonStyle())
                        Button(action: {
                            let result = app.forceTerminate()
                            print("Force terminate result: \(result)")
                        }) {
                            Image(systemName: "xmark.octagon.fill")
                                .foregroundColor(.red)
                        }
                        .buttonStyle(BorderlessButtonStyle())
                    }
                    .padding(6)
                    .background(
                        RoundedRectangle(cornerRadius: 8)
                            .fill(model.selectedApp == app ?
                                  Color.blue.opacity(0.3) :
                                  Color.white.opacity(0.1)
                            )
                    )
                    .onHover { hovering in
                        model.selectedApp = hovering ? app : nil
                    }
                    .onTapGesture {
                        app.activate(options: [.activateAllWindows])
                        onAppSelected?()
                    }
                    .animation(.easeInOut(duration: 0.1), value: model.selectedApp)
                }
            }

            Text("Installed Apps")
                .font(.title2)
                .fontWeight(.bold)
                .foregroundColor(.primary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.vertical, 14) 
                .padding(.horizontal, 16)

            ForEach(model.filteredInstalledApps, id: \.id) { app in
                HStack {
                    Image(nsImage: app.icon)
                        .resizable()
                        .frame(width: 32, height: 32)
                        .cornerRadius(6)

                    Text(app.name)
                        .font(.headline)
                        .foregroundColor(.primary)
                    Spacer()
                }
                .padding(6)
                .background(
                    RoundedRectangle(cornerRadius: 8)
                        .fill(model.selectedInstalledApp == app ?
                              Color.blue.opacity(0.3) :
                              Color.white.opacity(0.1)
                        )
                )
                .onTapGesture {
                    NSWorkspace.shared.launchApplication(app.path)
                    	onAppSelected?()
                }
                .onHover { hovering in
                    model.selectedInstalledApp = hovering ? app : nil
                }
            }
        }
        .padding(12)
        .background(.clear)
    }
}
