import SwiftUI

@main
struct MuscuWatchApp: App {
    @StateObject private var store = WatchStore()

    var body: some Scene {
        WindowGroup {
            TabView {
                WatchProgramView()
                WatchCaloriesView()
            }
            .tabViewStyle(.verticalPage)
            .environmentObject(store)
            .onAppear { store.start() }
        }
    }
}
