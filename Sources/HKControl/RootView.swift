import SwiftUI

struct RootView: View {
    @StateObject private var midiManager = MIDIManager()
    @StateObject private var presetStore = PresetStore()

    var body: some View {
        TabView {
            ControlView(midiManager: midiManager, presetStore: presetStore)
                .tabItem {
                    Label("Control", systemImage: "switch.2")
                }

            SettingsView(midiManager: midiManager, presetStore: presetStore)
                .tabItem {
                    Label("Ajustes", systemImage: "slider.horizontal.3")
                }
        }
    }
}

struct AppBackground: View {
    var body: some View {
        LinearGradient(
            colors: [
                Color(red: 0.94, green: 0.97, blue: 0.99),
                Color(red: 0.89, green: 0.93, blue: 0.96),
                Color(red: 0.96, green: 0.94, blue: 0.90)
            ],
            startPoint: .topLeading,
            endPoint: .bottomTrailing
        )
        .ignoresSafeArea()
    }
}
