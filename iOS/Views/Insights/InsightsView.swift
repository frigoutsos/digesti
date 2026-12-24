//
//  InsightsView.swift
//
//  This view displays episode insights to the user.
//
import SwiftUI
import SwiftData

struct InsightsView: View {
    // Get a list of episodes, reverse sorted by time
    @Query(sort: \Episode.onset, order: .reverse) private var episodes: [Episode]
    
    // Get a list of meals, reverse sorted by time
    @Query(sort: \Meal.date, order: .reverse) private var meals: [Meal]

    // State to keep track of our ViewModel object
    @State private var viewModel = InsightsViewModel()
    
    // State to keep track of our HealthKit service object
    @ObservedObject var healthService = HealthKitService.shared
    
    // Store these as computed properties to avoid recalculating
    var filteredEpisodes: [Episode] {
        viewModel.episodesInRange(from: episodes)
    }
    var filteredMeals: [Meal] {
        viewModel.mealsInRange(from: meals)
    }

    private var currentAverages: SymptomAverages? {
        computeAverages(for: filteredEpisodes)
    }

    private var linkedFoodCount: Int {
        computeFoodImpacts(episodes: filteredEpisodes, meals: filteredMeals).count
    }
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                pageHeader

                if !filteredEpisodes.isEmpty {
                    HStack(spacing: 10) {
                        summaryTile(
                            value: "\(filteredEpisodes.count)",
                            title: "Episodes",
                            icon: "waveform.path.ecg",
                            tint: .accentColor
                        )
                        summaryTile(
                            value: currentAverages.map { String(format: "%.1f/5", $0.intensity) } ?? "—",
                            title: "Avg. intensity",
                            icon: "speedometer",
                            tint: .orange
                        )
                        summaryTile(
                            value: "\(linkedFoodCount)",
                            title: "Foods linked",
                            icon: "fork.knife",
                            tint: .green
                        )
                    }
                }

                Picker("Range", selection: $viewModel.selectedRange) {
                    ForEach(InsightsRange.allCases) { range in
                        Text(range.rawValue).tag(range)
                    }
                }
                .pickerStyle(.segmented)
                .padding(5)
                .background(
                    Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 15)
                )
                
                if filteredEpisodes.isEmpty {
                    ContentUnavailableView(
                        "No episodes",
                        systemImage: "chart.bar.xaxis",
                        description: Text("Log some episodes to see insights.")
                    )
                    .frame(maxWidth: .infinity, minHeight: 220)
                    .background(
                        Color(.secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 20)
                    )
                } else {
                    // Trend averages card
                    TrendsCardView(
                        currentEpisodes: filteredEpisodes,
                        allTimeEpisodes: episodes,
                        range: viewModel.selectedRange)
                        .frame(maxWidth: 520)
                    
                    // Stress impact card
                    StressCorrelationCardView(
                        episodes: filteredEpisodes,
                        range: viewModel.selectedRange
                    )
                    .frame(maxWidth: 520)

                    // Trigger foods ranked by composite impact
                    TriggersCardView(episodes: filteredEpisodes, meals: filteredMeals)
                        .frame(maxWidth: 520)
                    
                    // Worst single offender per symptom
                    WorstOffendersCardView(episodes: filteredEpisodes, meals: filteredMeals)
                        .frame(maxWidth: 520)
                    
                    // Sleep insights
                    SleepInsightCardView(
                        episodes: filteredEpisodes,
                        range: viewModel.selectedRange
                    )
                        .frame(maxWidth: 520)
                    
                    // Heart rate variability insights
                    HRVInsightCardView(
                        episodes: filteredEpisodes,
                        range: viewModel.selectedRange
                    )
                        .frame(maxWidth: 520)
                    
                    // Activity insights
                    ActivityInsightCardView(
                        episodes: filteredEpisodes,
                        range: viewModel.selectedRange
                    )
                        .frame(maxWidth: 520)
                    
                    // Dietary insights
                    DietaryInsightCardView(
                        episodes: filteredEpisodes,
                        range: viewModel.selectedRange
                    )
                        .frame(maxWidth: 520)
                }
            }
            .padding(.horizontal)
            .padding(.top, 16)
            .padding(.bottom, 32)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Insights")
    }

    private var pageHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("See your patterns")
                .font(.title2.weight(.bold))

            Text("Explore how your symptoms connect with meals and health data.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func summaryTile(value: String, title: String, icon: String, tint: Color) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(tint)

            Text(value)
                .font(.system(.title3, design: .rounded, weight: .bold))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(0.75)

            Text(title)
                .font(.caption)
                .foregroundStyle(.secondary)
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        }
        .frame(maxWidth: .infinity, minHeight: 84, alignment: .leading)
        .padding(12)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 16)
        )
    }
}
