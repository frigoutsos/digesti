//
//  AppWidgetBundle.swift
//
//  Creates a bundle that declares all the widgets provided by the app.
//
import WidgetKit
import SwiftUI

@main
struct AppWidgetBundle: WidgetBundle {
    var body: some Widget {
        LogEpisodeControl()
        LogMealControl()
        EpisodeHistoryControl()
        MealHistoryControl()
        InsightsControl()
        LogEpisodeHomeScreenWidget()
        LogMealHomeScreenWidget()
        EpisodeHistoryHomeScreenWidget()
        MealHistoryHomeScreenWidget()
        InsightsHomeScreenWidget()
    }
}

struct HomeScreenWidgetCard: View {
    let title: String
    let category: String
    let symbol: String
    let tint: Color

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top) {
                Image(systemName: symbol)
                    .font(.system(size: 21, weight: .semibold))
                    .foregroundStyle(tint)
                    .frame(width: 48, height: 48)
                    .background(tint.opacity(0.15), in: RoundedRectangle(cornerRadius: 16, style: .continuous))

                Spacer(minLength: 8)

                Image(systemName: "arrow.up.right")
                    .font(.system(size: 10, weight: .bold))
                    .foregroundStyle(tint.opacity(0.8))
                    .frame(width: 26, height: 26)
                    .background(tint.opacity(0.1), in: Circle())
            }

            Spacer(minLength: 12)

            Text(category)
                .font(.system(size: 10, weight: .bold, design: .rounded))
                .tracking(1)
                .foregroundStyle(tint)
                .lineLimit(1)

            Text(title)
                .font(.system(.headline, design: .rounded, weight: .semibold))
                .foregroundStyle(.primary)
                .lineLimit(2)
                .minimumScaleFactor(0.82)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 3)
        }
        .padding(16)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        .contentShape(Rectangle())
    }
}
