//
//  App.swift
//
//  This contains the App's top level logic.
//
import SwiftUI
import SwiftData

@main
struct MyApp: App {
    // Get the user's preference for a theme
    @AppStorage("appTheme") private var appThemeRawValue: String = AppTheme.system.rawValue
    private let modelContainer: ModelContainer

    init() {
        let schema = Schema([Episode.self, Meal.self])
        let configuration = ModelConfiguration(
            schema: schema,
            cloudKitDatabase: .automatic
        )

        do {
            modelContainer = try ModelContainer(
                for: schema,
                configurations: [configuration]
            )
        } catch {
            fatalError("Failed to create the model container: \(error)")
        }
    }

    private var selectedTheme: AppTheme {
        AppTheme(rawValue: appThemeRawValue) ?? .system
    }
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                // Allow for custom appearance set by user (do not always use system)
                .preferredColorScheme(selectedTheme.colorScheme)
        }
        .modelContainer(modelContainer)
    }
}
