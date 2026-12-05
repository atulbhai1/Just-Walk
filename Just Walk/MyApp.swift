import SwiftUI
import SwiftData

@main struct MyApp: App {
    @Environment(\.scenePhase) private var scenePhase

    // Created here (rather than with .modelContainer(for:)) so the scheduler can use the same store
    private let container: ModelContainer = {
        do {
            return try ModelContainer(for: Pass.self, ScheduledPass.self)
        } catch {
            fatalError("Could not create the SwiftData store: \(error)")
        }
    }()

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
        .modelContainer(container)
        .onChange(of: scenePhase) { _, phase in
            // Book any upcoming scheduled passes each time the app comes to the foreground
            if phase == .active {
                Task { await PassScheduler.bookUpcoming(in: container.mainContext) }
            }
        }
    }
}
