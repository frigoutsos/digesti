//
//  CalendarView.swift
//
//  This view displays episodes on a calendar of the current month.
//
import SwiftUI
import SwiftData

struct CalendarView: View {
    // Get a list of episodes, reverse sorted by time
    @Query(sort: \Episode.onset, order: .reverse) private var episodes: [Episode]
    
    // State to keep track of our ViewModel object
    @State private var viewModel = CalendarViewModel()
    
    // State to keep track of index for days with potentially multiple episodes
    @State private var currentIndex = 0
    @State private var calendarSelectedDate: Date?

    private var selectedDayEpisodes: [Episode] {
        viewModel.selectedDayEpisodes
    }

    private var selectedDateEpisodeCount: Int {
        guard let calendarSelectedDate else { return 0 }
        return episodes.filter {
            Calendar.current.isDate($0.onset, inSameDayAs: calendarSelectedDate)
        }.count
    }

    private var calendarFooterMessage: String {
        if episodes.isEmpty {
            return "Log an episode and it will appear on your calendar."
        }
        guard let calendarSelectedDate else {
            return "Marked dates have episodes. Select one to view details."
        }
        guard selectedDateEpisodeCount > 0 else {
            return "No episodes on \(calendarSelectedDate.formatted(date: .long, time: .omitted))."
        }
        return "\(selectedDateEpisodeCount) episode\(selectedDateEpisodeCount == 1 ? "" : "s") logged on this day."
    }

    private var calendarFooterSymbol: String {
        if episodes.isEmpty { return "plus.circle" }
        if calendarSelectedDate == nil { return "hand.tap" }
        return selectedDateEpisodeCount > 0 ? "checkmark.circle.fill" : "calendar"
    }
    
    var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                calendarHeader

                HStack(spacing: 12) {
                    calendarStat(
                        value: episodes.count,
                        title: "Episodes",
                        icon: "waveform.path.ecg"
                    )
                    calendarStat(
                        value: viewModel.episodeDays.count,
                        title: "Days logged",
                        icon: "calendar"
                    )
                }

                VStack(alignment: .leading, spacing: 12) {
                    HStack {
                        Label("Episode calendar", systemImage: "calendar")
                            .font(.headline)
                        Spacer()
                        Circle()
                            .fill(Color.accentColor)
                            .frame(width: 8, height: 8)
                        Text("Episode logged")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    CalendarUIKitView(
                        selectedDate: $calendarSelectedDate,
                        episodeDays: viewModel.episodeDays
                    )
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(maxWidth: 360)
                    .frame(maxWidth: .infinity)
                }
                .padding(16)
                .background(
                    Color(.secondarySystemGroupedBackground),
                    in: RoundedRectangle(cornerRadius: 20)
                )

                Label(calendarFooterMessage, systemImage: calendarFooterSymbol)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(14)
                    .background(
                        Color(.secondarySystemGroupedBackground),
                        in: RoundedRectangle(cornerRadius: 16)
                    )
            }
            .padding()
            .frame(maxWidth: 520)
            .frame(maxWidth: .infinity)
        }
        .background(Color(.systemGroupedBackground))
        .navigationTitle("Calendar")
        .onChange(of: episodes, initial: true) { _, updatedEpisodes in
            viewModel.episodes = updatedEpisodes

            if selectedDayEpisodes.isEmpty {
                currentIndex = 0
                if viewModel.showInfo {
                    viewModel.showInfo = false
                }
            } else {
                currentIndex = min(currentIndex, selectedDayEpisodes.count - 1)
            }
        }
        .onChange(of: calendarSelectedDate) { _, selectedDate in
            guard let selectedDate else { return }
            currentIndex = 0
            viewModel.updateSelectedDate(selectedDate)
        }
        .onChange(of: viewModel.showInfo) { _, isShowing in
            guard !isShowing else { return }
            calendarSelectedDate = nil
            currentIndex = 0
        }
        // If the user clicks on a date, pop up a sheet with an episode card
        .sheet(isPresented: $viewModel.showInfo) {
            NavigationStack {
                VStack(spacing: 0) {
                    if selectedDayEpisodes.indices.contains(currentIndex) {
                        EpisodeView(
                            episodeToView: selectedDayEpisodes[currentIndex]
                        )
                    } else {
                        ContentUnavailableView(
                            "No Episodes",
                            systemImage: "calendar",
                            description: Text("There are no episodes for this day.")
                        )
                    }

                    if selectedDayEpisodes.count > 1 {
                        episodeNavigation(count: selectedDayEpisodes.count)
                    }
                }
                .padding(.vertical)
                .navigationTitle("Episodes for \(viewModel.selectedDate.formatted(.dateTime.day().month()))")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .topBarTrailing) {
                        Button {
                            viewModel.showInfo = false
                        } label: {
                            Image(systemName: "xmark")
                        }
                        .accessibilityLabel("Close episodes")
                    }
                }
            }
        }
    }

    private var calendarHeader: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Your symptom calendar")
                .font(.title2.weight(.bold))

            Text("See how your episodes are distributed over time.")
                .font(.subheadline)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func calendarStat(value: Int, title: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.accent)
                .frame(width: 36, height: 36)
                .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 11))

            VStack(alignment: .leading, spacing: 2) {
                Text(value.formatted())
                    .font(.headline)
                    .contentTransition(.numericText())
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(
            Color(.secondarySystemGroupedBackground),
            in: RoundedRectangle(cornerRadius: 16)
        )
    }

    private func episodeNavigation(count: Int) -> some View {
        HStack {
            Button {
                withAnimation {
                    currentIndex -= 1
                }
            } label: {
                Image(systemName: "chevron.backward")
            }
            .buttonStyle(.bordered)
            .disabled(currentIndex == 0)
            .accessibilityLabel("Previous episode")

            Spacer()

            Text("Episode \(currentIndex + 1) of \(count)")
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .padding(.horizontal, 12)
                .padding(.vertical, 8)
                .background(.secondary.opacity(0.12), in: Capsule())
                .accessibilityLabel("Episode \(currentIndex + 1) of \(count)")

            Spacer()

            Button {
                withAnimation {
                    currentIndex += 1
                }
            } label: {
                Image(systemName: "chevron.forward")
            }
            .buttonStyle(.bordered)
            .disabled(currentIndex == count - 1)
            .accessibilityLabel("Next episode")
        }
        .padding(.horizontal)
    }
}
