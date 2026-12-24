//
//  HistoryView.swift
//
//  This view displays the user's episodes as a searchable scrollable list.
//

import SwiftUI
import SwiftData

struct HistoryView: View {
    // Access the configured model context
    @Environment(\.modelContext) private var modelContext
    
    // Get a list of episodes, reverse sorted by time
    @Query(sort: \Episode.onset, order: .reverse) private var episodes: [Episode]
    
    // Get a list of meals, reverse sorted by time
    @Query(sort: \Meal.date, order: .reverse) private var meals: [Meal]
    
    // State to keep track of our ViewModel object
    @State private var viewModel = HistoryViewModel()
    
    // Track our navigation manager component
    @Bindable var navigationManager: NavigationManager

    var body: some View {
        NavigationStack {
            // Allow user to go between viewing episodes and meals
            VStack {
                Picker("History Type", selection: $navigationManager.activeHistory) {
                    ForEach(NavigationManager.HistoryType.allCases) { type in
                        Text(type.rawValue).tag(type)
                    }
                }
                .pickerStyle(.segmented)
                .padding(.horizontal)
                
                // Choose which history to show depending on the user's selection
                switch navigationManager.activeHistory {
                case .episode:
                    episodeView
                case .meal:
                    mealView
                case .none:
                    episodeView
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .navigationTitle("History")
        }
    }
    
    // Display episodes if the user selected to view episodes
    private var episodeView: some View {
        List {
            let filteredEpisodes = viewModel.filteredEpisodes(from: episodes)
            let episodesByDay = Dictionary(grouping: filteredEpisodes) {
                Calendar.current.startOfDay(for: $0.onset)
            }
            let days = episodesByDay.keys.sorted(by: >)

            // If the list is empty, and the user is not searching, say there is nothing to display
            if (filteredEpisodes.isEmpty && viewModel.searchText.isEmpty) {
                ContentUnavailableView("No Episodes",
                                       systemImage: "clock.arrow.trianglehead.counterclockwise.rotate.90",
                                       description: Text("No episodes to display."))
                    .listRowBackground(Color.clear)
                    .foregroundStyle(.secondary)
            }
            
            // If the user is searching, and there are no hits, say that there were no hits
            if (!viewModel.searchText.isEmpty && filteredEpisodes.isEmpty) {
                ContentUnavailableView("No Results",
                                       systemImage: "magnifyingglass",
                                       description: Text("No episodes matching \(viewModel.searchText) found."))
                    .listRowBackground(Color.clear)
                    .foregroundStyle(.secondary)
            // Otherwise, if there are episodes, display them filtered (will display all if the user is not searching)
            } else if (!filteredEpisodes.isEmpty) {
                // If the user is searching, tell them that we are displaying results
                if (!viewModel.searchText.isEmpty) {
                    Text("Search results for \(viewModel.searchText): ")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                
                ForEach(days, id: \.self) { day in
                    Section {
                        let dayEpisodes = episodesByDay[day] ?? []
                        ForEach(dayEpisodes) { episode in
                            Button {
                                viewModel.selectedEpisode = episode
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(episode.onset.formatted(date: .omitted, time: .shortened))
                                        .font(.headline)
                                        .foregroundStyle(.primary)

                                    Text("Bowel movement: \(episode.movement.formatted(date: .abbreviated, time: .shortened))")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)

                                    Text("Intensity: \(episode.intensity)/5 · Stress: \(episode.stress)/5\(episode.bloating ? " · Bloating" : "")")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete { indexSet in
                            indexSet.map { dayEpisodes[$0] }.forEach(modelContext.delete)
                            do {
                                try modelContext.save()
                            } catch {
                                print("Failed to delete episode: ", error)
                            }
                        }
                    } header: {
                        Text(day.formatted(date: .long, time: .omitted))
                    }
                }
            }
        }
        .searchable(text: $viewModel.searchText, prompt: "Search episodes…")
        .autocorrectionDisabled()
        .sheet(item: $viewModel.selectedEpisode) { episode in
            episodeSheet(for: episode)
        }
    }
    
    // Show the episode summary and provide a separate route to editing.
    private func episodeSheet(for episode: Episode) -> some View {
        EpisodeHistorySheet(episode: episode)
    }
    
    // Display meals if the user selected to view meals
    private var mealView: some View {
        List {
            let filteredMeals = viewModel.filteredMeals(from: meals)
            let mealsByDay = Dictionary(grouping: filteredMeals) {
                Calendar.current.startOfDay(for: $0.date)
            }
            let days = mealsByDay.keys.sorted(by: >)

            if filteredMeals.isEmpty && viewModel.searchText.isEmpty {
                ContentUnavailableView("No Meals",
                                       systemImage: "clock.arrow.trianglehead.counterclockwise.rotate.90",
                                       description: Text("No meals to display."))
                    .listRowBackground(Color.clear)
                    .foregroundStyle(.secondary)
            }
            
            if !viewModel.searchText.isEmpty && filteredMeals.isEmpty {
                ContentUnavailableView("No Results",
                                       systemImage: "magnifyingglass",
                                       description: Text("No meals matching \(viewModel.searchText) found."))
                    .listRowBackground(Color.clear)
                    .foregroundStyle(.secondary)
            } else if !filteredMeals.isEmpty {
                if !viewModel.searchText.isEmpty {
                    Text("Search results for \(viewModel.searchText): ")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }

                ForEach(days, id: \.self) { day in
                    Section {
                        let dayMeals = mealsByDay[day] ?? []
                        ForEach(dayMeals) { meal in
                            Button {
                                viewModel.selectedMeal = meal
                            } label: {
                                VStack(alignment: .leading, spacing: 6) {
                                    Text(meal.date.formatted(date: .omitted, time: .shortened))
                                        .font(.headline)
                                        .foregroundStyle(.primary)

                                    Text(meal.foods.map(\.name).joined(separator: ", "))
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                        .lineLimit(2)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(Rectangle())
                            }
                            .buttonStyle(.plain)
                        }
                        .onDelete { indexSet in
                            indexSet.map { dayMeals[$0] }.forEach(modelContext.delete)
                            do {
                                try modelContext.save()
                            } catch {
                                print("Failed to delete meal: ", error)
                            }
                        }
                    } header: {
                        Text(day.formatted(date: .long, time: .omitted))
                    }
                }
            }
        }
        .searchable(text: $viewModel.searchText, prompt: "Search meals…")
        .autocorrectionDisabled()
        .sheet(item: $viewModel.selectedMeal) { meal in
            MealEditorSheet(meal: meal)
        }
    }
}

private struct EpisodeHistorySheet: View {
    @Environment(\.dismiss) private var dismiss
    @State private var isEditing = false

    let episode: Episode

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 16) {
                    EpisodeView(episodeToView: episode)

                    HStack {
                        Spacer()
                        Button {
                            isEditing = true
                        } label: {
                            Label("Edit Episode", systemImage: "pencil")
                        }
                        .controlSize(.small)
                        .buttonStyle(.borderedProminent)
                        .tint(.accent)
                        Spacer()
                    }
                    .padding(.bottom)
                }
            }
            .navigationTitle("Episode Summary")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                }
            }
            .sheet(isPresented: $isEditing) {
                EpisodeLoggingView(episodeToEdit: episode)
            }
        }
        .background(Color(.systemGroupedBackground))
    }
}

private struct MealEditorSheet: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var modelContext

    let meal: Meal

    @State private var selectedFoods: [Food]
    @State private var searchText = ""
    @State private var showingSaveError = false
    @State private var saveErrorMessage = ""

    private let allFoods = getFoods()

    init(meal: Meal) {
        self.meal = meal
        _selectedFoods = State(initialValue: meal.foods)
    }

    private var foodsToAdd: [Food] {
        let unselectedFoods = allFoods.filter { food in
            !selectedFoods.contains { $0.id == food.id }
        }
        guard !searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return []
        }
        return unselectedFoods.filter {
            $0.name.localizedCaseInsensitiveContains(searchText)
                || $0.description.localizedCaseInsensitiveContains(searchText)
        }
    }

    var body: some View {
        NavigationStack {
            List {
                Section("Logged Foods") {
                    if selectedFoods.isEmpty {
                        Text("No foods logged for this meal.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(selectedFoods) { food in
                            HStack(spacing: 12) {
                                Button {
                                    selectedFoods.removeAll { $0.id == food.id }
                                } label: {
                                    Image(systemName: "minus.circle.fill")
                                        .foregroundStyle(.red)
                                }
                                .buttonStyle(.plain)
                                .accessibilityLabel("Remove \(food.name)")

                                Text(food.name)
                            }
                        }
                        .onDelete { indexSet in
                            selectedFoods.remove(atOffsets: indexSet)
                        }
                    }
                }

                Section("Add Foods") {
                    if searchText.isEmpty {
                        Text("Search to add foods to this meal.")
                            .foregroundStyle(.secondary)
                    } else if foodsToAdd.isEmpty {
                        Text("No matching foods to add.")
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(foodsToAdd) { food in
                            Button {
                                selectedFoods.append(food)
                            } label: {
                                HStack {
                                    Text(food.name)
                                        .foregroundStyle(.primary)
                                    Spacer()
                                    Image(systemName: "plus.circle")
                                        .foregroundStyle(.tint)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("Edit Meal")
            .navigationBarTitleDisplayMode(.inline)
            .searchable(text: $searchText, prompt: "Search foods to add…")
            .autocorrectionDisabled()
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Cancel", role: .cancel) {
                        dismiss()
                    }
                }

                ToolbarItem(placement: .topBarTrailing) {
                    Button("Save", action: saveChanges)
                }
            }
            .alert("Unable to Save Meal", isPresented: $showingSaveError) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(saveErrorMessage)
            }
        }
    }

    private func saveChanges() {
        meal.foods = selectedFoods
        do {
            try modelContext.save()
            dismiss()
        } catch {
            saveErrorMessage = error.localizedDescription
            showingSaveError = true
        }
    }
}
