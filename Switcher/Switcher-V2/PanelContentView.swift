//
//  PanelContentView.swift
//  Switcher
//
//  Created by Juan Pablo Pardal on 24/8/25.
//

import Foundation

import SwiftUI

struct PanelContentView: View {
    
    var onAppSelected: () -> Void
    @ObservedObject var model: RunningAppsViewModelV2
    @FocusState private var searchFieldIsFocused: Bool

    var body: some View {
        VStack(spacing: 8) {
            HStack {
                Image(systemName: "magnifyingglass")
                    .foregroundColor(.secondary)
                    .padding(.leading, 8)

                TextField("Find app...", text: $model.searchField)
                    .textFieldStyle(PlainTextFieldStyle())
                    .padding(.vertical, 10)
                    .padding(.horizontal, 4)
            }
            .frame(maxWidth: .infinity, minHeight: 44)
            .background(
                RoundedRectangle(cornerRadius: 100)
                    .fill(Color.black.opacity(0.1)) // sutil y sin rectángulo fuerte
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.white.opacity(0.15), lineWidth: 0.5) // borde MUY suave
            )
            .padding(.horizontal, 12)
            .padding(.top, 12)
            .onChange(of: model.searchField) { oldValue, newValue in
                model.onNewInputValue()
            }
            
            RunningAppsViewV2(
                onAppSelected: onAppSelected,
                model: model
                
            )
            .padding(.horizontal, 12)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
    }
}

