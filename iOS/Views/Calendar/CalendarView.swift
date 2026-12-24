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
    
    var body: some View {
        VStack(spacing: 0) {
            // Display our calendar
            CalendarUIKitView(
                selectedDate: $calendarSelectedDate,
                episodeDays: viewModel.episodeDays
            )
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(.accent)
            .frame(maxWidth: 325)
            .padding(.horizontal)
            .frame(maxWidth: .infinity)
            
            Divider()
            
            // Prompt the user to select a date on the calendar to see an episode card
            Text("Select a marked day to view its episodes.")
                .multilineTextAlignment(.center)
                .foregroundStyle(Color.secondary)
                .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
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
        .background(Color(.systemGroupedBackground))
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
