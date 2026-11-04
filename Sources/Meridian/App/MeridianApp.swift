import SwiftUI

@main
struct MeridianApp: App {
    @State private var store = ClockStore()

    var body: some Scene {
        MenuBarExtra {
            PopoverView()
                .environment(store)
        } label: {
            MenuBarLabel(store: store)
        }
        .menuBarExtraStyle(.window)

        Settings {
            SettingsView()
                .environment(store)
        }
    }
}

/// What's drawn in the menu bar itself.
struct MenuBarLabel: View {
    let store: ClockStore

    var body: some View {
        let text = store.menuBarText
        if text.isEmpty {
            Image(systemName: "globe")
        } else if store.showMenuBarIcon {
            Text("\(Image(systemName: "globe"))  \(text)").monospacedDigit()
        } else {
            Text(text).monospacedDigit()
        }
    }
}
