import SwiftUI
import AppKit

// Custom NSApplicationDelegate to handle URL schemes and window activation
class AppDelegate: NSObject, NSApplicationDelegate {
    func application(_ application: NSApplication, open urls: [URL]) {
        for url in urls {
            NotificationCenter.default.post(name: .oauthCallback, object: url)
        }
    }
    
    func applicationDidFinishLaunching(_ notification: Notification) {
        // Ensure the app can receive focus
        NSApp.setActivationPolicy(.regular)
        NSApp.activate(ignoringOtherApps: true)
        
        // Make sure the main window becomes key
        DispatchQueue.main.async {
            if let window = NSApp.mainWindow ?? NSApp.windows.first {
                window.makeKeyAndOrderFront(nil)
                window.makeMain()
            }
        }
    }
    
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        // When app is clicked in dock, make sure window becomes key
        if let window = NSApp.mainWindow ?? NSApp.windows.first {
            window.makeKeyAndOrderFront(nil)
            window.makeMain()
        }
        return true
    }
}

extension Notification.Name {
    static let oauthCallback = Notification.Name("OAuthCallback")
}

@main
struct RedditPosterApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var appDelegate
    
    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .windowStyle(.hiddenTitleBar)
        .windowResizability(.contentSize)
        .defaultSize(width: 1000, height: 700)
    }
}
