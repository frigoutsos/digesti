//
//  SettingsViewModel.swift
//
//  ViewModel to hold computations related to the settings view.
//
import SwiftUI
import SwiftData

@Observable
class SettingsViewModel {
    // Function to clear the app's data
    func clearAllData(modelContext: ModelContext) {
        do {
            let episodes = try modelContext.fetch(FetchDescriptor<Episode>())
            let meals = try modelContext.fetch(FetchDescriptor<Meal>())

            for episode in episodes { modelContext.delete(episode) }
            for meal in meals { modelContext.delete(meal) }

            try modelContext.save()
            print("All data cleared.")
        } catch {
            print("Failed to clear data: \(error)")
        }
    }

    func clearEpisodes(modelContext: ModelContext) {
        do {
            let episodes = try modelContext.fetch(FetchDescriptor<Episode>())
            for episode in episodes {
                modelContext.delete(episode)
            }
            try modelContext.save()
            print("Episode data cleared.")
        } catch {
            print("Failed to clear episode data: \(error)")
        }
    }

    func clearMeals(modelContext: ModelContext) {
        do {
            let meals = try modelContext.fetch(FetchDescriptor<Meal>())
            for meal in meals {
                modelContext.delete(meal)
            }
            try modelContext.save()
            print("Meal data cleared.")
        } catch {
            print("Failed to clear meal data: \(error)")
        }
    }
}
