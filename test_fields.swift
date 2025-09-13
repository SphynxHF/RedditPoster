#!/usr/bin/env swift

import SwiftUI
import AppKit

// Simple test app to isolate text field issues
struct SimpleTestApp: App {
    var body: some Scene {
        WindowGroup {
            TestView()
        }
        .windowStyle(.hiddenTitleBar)
    }
}

struct TestView: View {
    @State private var text1 = ""
    @State private var text2 = ""
    @State private var text3 = ""
    @FocusState private var focusedField: Int?
    
    var body: some View {
        VStack(spacing: 20) {
            Text("Text Field Test")
                .font(.title)
                .padding()
            
            VStack(alignment: .leading, spacing: 10) {
                Text("Field 1:")
                TextField("Type here...", text: $text1)
                    .textFieldStyle(.roundedBorder)
                    .focused($focusedField, equals: 1)
                    .onTapGesture {
                        activateWindow()
                        focusedField = 1
                    }
                
                Text("Field 2:")
                TextField("Type here...", text: $text2)
                    .textFieldStyle(.roundedBorder)
                    .focused($focusedField, equals: 2)
                    .onTapGesture {
                        activateWindow()
                        focusedField = 2
                    }
                
                Text("Text Area:")
                TextEditor(text: $text3)
                    .frame(height: 100)
                    .focused($focusedField, equals: 3)
                    .onTapGesture {
                        activateWindow()
                        focusedField = 3
                    }
                    .overlay(
                        RoundedRectangle(cornerRadius: 8)
                            .stroke(Color.gray, lineWidth: 1)
                    )
            }
            .padding()
            
            Text("Debug Info:")
            Text("Focused Field: \(focusedField ?? -1)")
            Text("Field 1 Text: '\(text1)'")
            Text("Field 2 Text: '\(text2)'")
            
            Button("Test Focus Field 1") {
                focusedField = 1
            }
            
            Spacer()
        }
        .frame(width: 400, height: 500)
        .onAppear {
            activateWindow()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) {
                focusedField = 1
            }
        }
    }
    
    private func activateWindow() {
        DispatchQueue.main.async {
            NSApp.activate(ignoringOtherApps: true)
            if let window = NSApp.mainWindow ?? NSApp.windows.first {
                window.makeKeyAndOrderFront(nil)
                window.makeFirstResponder(window.contentView)
            }
        }
    }
}

@main
struct TestApp: App {
    var body: some Scene {
        WindowGroup {
            TestView()
        }
    }
}