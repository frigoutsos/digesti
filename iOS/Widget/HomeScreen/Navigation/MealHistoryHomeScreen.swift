//
//  MealHistoryHomeScreen.swift
//
//  Home screen widget to view meal history.
//
import SwiftUI
import WidgetKit
import AppIntents

struct MealHistoryHomeScreenEntry: TimelineEntry {
    let date: Date
}

struct MealHistoryHomeScreenProvider: TimelineProvider {
    func placeholder(in context: Context) -> MealHistoryHomeScreenEntry {
        MealHistoryHomeScreenEntry(date: .now)
    }
    
    func getSnapshot(in context: Context, completion: @escaping (MealHistoryHomeScreenEntry) -> Void) {
        completion(MealHistoryHomeScreenEntry(date: .now))
    }
    
    func getTimeline(in context: Context, completion: @escaping (Timeline<MealHistoryHomeScreenEntry>) -> Void) {
        completion(Timeline(entries: [MealHistoryHomeScreenEntry(date: .now)],
                            policy: .never))
    }
}

struct MealHistoryHomeScreenEntryView: View {
    var body: some View {
        Button(intent: ViewMealHistoryIntent()) {
            HomeScreenWidgetCard(
                title: "Meal History",
                category: "YOUR JOURNAL",
                symbol: "checkmark.arrow.trianglehead.counterclockwise",
                tint: .teal
            )
        }
        .buttonStyle(.plain)
        .containerBackground(for: .widget) {
            Color.teal.opacity(0.10)
        }
    }
}

struct MealHistoryHomeScreenWidget: Widget {
    let kind: String = "dev.daemon.digesti.MealHistoryHomeScreenWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: MealHistoryHomeScreenProvider()) { entry in
            MealHistoryHomeScreenEntryView()
        }
        .configurationDisplayName("Meal History")
        .description("Quickly view meal history from your home screen.")
        .supportedFamilies([.systemSmall])
    }
}
