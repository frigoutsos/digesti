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
    @AppStorage("hasRequestedHealthAccess") private var hasRequestedHealthAccess = false
    @State private var isRequestingHealthAccess = false
    @State private var showingRangeEditor = false
    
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
                            tint: .accentColor
                        )
                        summaryTile(
                            value: "\(linkedFoodCount)",
                            title: "Foods linked",
                            icon: "fork.knife",
                            tint: .accentColor
                        )
                    }
                }

                HStack(spacing: 10) {
                    Picker("Range", selection: $viewModel.selectedRange) {
                        ForEach(viewModel.pinnedRanges) { range in
                            Text(range.rawValue).tag(range)
                        }
                    }
                    .pickerStyle(.segmented)
                    .padding(5)
                    .background(
                        Color(.secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 15)
                    )

                    Button {
                        showingRangeEditor = true
                    } label: {
                        Image(systemName: "slider.horizontal.3")
                            .font(.headline)
                            .frame(width: 42, height: 42)
                            .background(
                                Color(.secondarySystemGroupedBackground),
                                in: RoundedRectangle(cornerRadius: 13)
                            )
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Edit insight time ranges")
                }
                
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
                }

                if hasRequestedHealthAccess {
                    healthInsightCards
                } else {
                    connectHealthCard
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
        .sheet(isPresented: $showingRangeEditor) {
            InsightsRangeEditor(viewModel: viewModel)
                .presentationDetents([.medium, .large])
                .presentationDragIndicator(.visible)
        }
    }

    @ViewBuilder
    private var healthInsightCards: some View {
        SleepInsightCardView(
            episodes: filteredEpisodes,
            range: viewModel.selectedRange
        )
        .frame(maxWidth: 520)

        HRVInsightCardView(
            episodes: filteredEpisodes,
            range: viewModel.selectedRange
        )
        .frame(maxWidth: 520)

        ActivityInsightCardView(
            episodes: filteredEpisodes,
            range: viewModel.selectedRange
        )
        .frame(maxWidth: 520)

        DietaryInsightCardView(
            episodes: filteredEpisodes,
            range: viewModel.selectedRange
        )
        .frame(maxWidth: 520)
    }

    private var connectHealthCard: some View {
        Button {
            guard !isRequestingHealthAccess else { return }
            isRequestingHealthAccess = true
            Task {
                await HealthKitService.shared.requestAuthorization()
                hasRequestedHealthAccess = true
                isRequestingHealthAccess = false
            }
        } label: {
            HStack(spacing: 14) {
                Image(systemName: "heart.text.square.fill")
                    .font(.title2)
                    .foregroundStyle(.pink)

                VStack(alignment: .leading, spacing: 4) {
                    Text("Connect to Apple Health")
                        .font(.headline)
                        .foregroundStyle(.primary)
                    Text("See how sleep, activity, and nutrition relate to your symptoms.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                }

                Spacer(minLength: 4)

                if isRequestingHealthAccess {
                    ProgressView()
                } else {
                    Image(systemName: "arrow.right")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                }
            }

            .padding()
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                Color(.secondarySystemGroupedBackground),
                in: RoundedRectangle(cornerRadius: 20)
            )
            .contentShape(RoundedRectangle(cornerRadius: 20))
        }
        .buttonStyle(.plain)
        .disabled(isRequestingHealthAccess)
        .frame(maxWidth: 520)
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

private struct InsightsRangeEditor: View {
    @Environment(\.dismiss) private var dismiss
    @Bindable var viewModel: InsightsViewModel

    var body: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(InsightsRange.allCases) { range in
                        let isPinned = viewModel.pinnedRanges.contains(range)

                        Button {
                            viewModel.togglePinned(range)
                        } label: {
                            HStack {
                                Text(range.rawValue)
                                    .foregroundStyle(.primary)
                                Spacer()
                                if isPinned {
                                    Image(systemName: "checkmark")
                                        .foregroundStyle(Color.accentColor)
                                }
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .disabled(
                            !isPinned
                                && viewModel.pinnedRanges.count >= InsightsViewModel.maximumPinnedRanges
                        )
                    }
                } footer: {
                    Text("Pin 1 to 3 ranges to keep them available on Insights.")
                }
            }
            .navigationTitle("Insight Time Ranges")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") {
                        dismiss()
                    }
                }
            }
        }
    }
}
