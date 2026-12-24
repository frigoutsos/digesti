//
//  InsightsHomeScreen.swift
//
//  Home screen widget to view insights.
//
import SwiftUI
import WidgetKit
import AppIntents

struct InsightsHomeScreenEntry: TimelineEntry {
    let date: Date
}

struct InsightsHomeScreenProvider: TimelineProvider {
    func placeholder(in context: Context) -> InsightsHomeScreenEntry {
        InsightsHomeScreenEntry(date: .now)
    }
    
    func getSnapshot(in context: Context, completion: @escaping (InsightsHomeScreenEntry) -> Void) {
        completion(InsightsHomeScreenEntry(date: .now))
    }
    
    func getTimeline(in context: Context, completion: @escaping (Timeline<InsightsHomeScreenEntry>) -> Void) {
        completion(Timeline(entries: [InsightsHomeScreenEntry(date: .now)],
                            policy: .never))
    }
}

struct InsightsHomeScreenEntryView: View {
    var body: some View {
        Button(intent: ViewInsightsIntent()) {
            HomeScreenWidgetCard(
                title: "View Insights",
                category: "DISCOVER",
                symbol: "lightbulb.fill",
                tint: .purple
            )
        }
        .buttonStyle(.plain)
        .containerBackground(for: .widget) {
            Color.purple.opacity(0.10)
        }
    }
}

struct InsightsHomeScreenWidget: Widget {
    let kind: String = "dev.daemon.digesti.InsightsHomeScreenWidget"
    
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: kind, provider: InsightsHomeScreenProvider()) { entry in
            InsightsHomeScreenEntryView()
        }
        .configurationDisplayName("View Insights")
        .description("Quickly view insights from your home screen.")
        .supportedFamilies([.systemSmall])
    }
}

