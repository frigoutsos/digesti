//
//  HistoryView.swift
//
//  This view displays the user's episodes as a searchable scrollable list.
//

import SwiftUI
import SwiftData
import UniformTypeIdentifiers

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
    @State private var showingCSVImporter = false
    @State private var showingCSVExporter = false
    @State private var exportDocument: HistoryCSVDocument?
    @State private var exportFilename = "Digesti-History"
    @State private var showingHistoryAlert = false
    @State private var historyAlertTitle = ""
    @State private var historyAlertMessage = ""

    var body: some View {
        NavigationStack {
            Group {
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
            .background(Color(.systemGroupedBackground))
            .navigationTitle("History")
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showingCSVImporter = true
                        } label: {
                            Label("Import CSV", systemImage: "square.and.arrow.down")
                        }

                        Button {
                            prepareEpisodeExport()
                        } label: {
                            Label("Export Episodes CSV", systemImage: "square.and.arrow.up")
                        }

                        Button {
                            prepareMealExport()
                        } label: {
                            Label("Export Meals CSV", systemImage: "square.and.arrow.up")
                        }
                    } label: {
                        Image(systemName: "square.and.arrow.up.on.square")
                    }
                    .accessibilityLabel("Import or export CSV")
                }
            }
            .fileImporter(
                isPresented: $showingCSVImporter,
                allowedContentTypes: [.commaSeparatedText]
            ) { result in
                importCSV(result)
            }
            .fileExporter(
                isPresented: $showingCSVExporter,
                document: exportDocument,
                contentType: .commaSeparatedText,
                defaultFilename: exportFilename
            ) { result in
                if case .failure(let error) = result {
                    guard !isCancellation(error) else { return }
                    presentHistoryAlert(
                        title: "Unable to Export History",
                        message: error.localizedDescription
                    )
                }
            }
            .alert(historyAlertTitle, isPresented: $showingHistoryAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text(historyAlertMessage)
            }
        }
    }

    private var historyHeader: some View {
        let isShowingEpisodes = navigationManager.activeHistory != .meal
        let totalCount = isShowingEpisodes ? episodes.count : meals.count
        let itemName = isShowingEpisodes ? "episodes" : "meals"
        let lastEntryDate = isShowingEpisodes ? episodes.first?.onset : meals.first?.date
        let lastEntryTitle = isShowingEpisodes ? "last episode" : "last meal"

        return VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 4) {
                Text("Your timeline")
                    .font(.title2.weight(.bold))

                Text("Episodes and meals, organized day by day.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }

            HStack(spacing: 12) {
                historyStat(value: "\(totalCount)", title: "Total \(itemName)", icon: "clock")
                historyStat(
                    value: timeSince(lastEntryDate),
                    title: "Since \(lastEntryTitle)",
                    icon: "timer"
                )
            }
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 8)
    }

    private func timeSince(_ date: Date?) -> String {
        guard let date else { return "—" }

        let seconds = max(0, Int(Date.now.timeIntervalSince(date)))
        let days = seconds / 86_400
        let hours = (seconds % 86_400) / 3_600
        let minutes = (seconds % 3_600) / 60

        if days > 0 {
            return "\(days)d \(hours)h"
        }
        if hours > 0 {
            return "\(hours)h \(minutes)m"
        }
        return "\(minutes)m"
    }

    private func historyStat(value: String, title: String, icon: String) -> some View {
        HStack(spacing: 10) {
            Image(systemName: icon)
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.accent)
                .frame(width: 36, height: 36)
                .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 11))

            VStack(alignment: .leading, spacing: 2) {
                Text(value)
                    .font(.headline)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                Text(title)
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }

            Spacer(minLength: 0)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 16))
    }

    private var episodeView: some View {
        List {
            historyHeader
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

            historySelector
                .listRowInsets(EdgeInsets(top: 0, leading: 10, bottom: 8, trailing: 10))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

            let filteredEpisodes = viewModel.filteredEpisodes(from: episodes)
            let isSearching = !viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            let episodesByDay = Dictionary(grouping: filteredEpisodes) {
                Calendar.current.startOfDay(for: $0.onset)
            }
            let days = episodesByDay.keys.sorted(by: >)

            if filteredEpisodes.isEmpty {
                ContentUnavailableView(
                    isSearching ? "No results" : "No episodes",
                    systemImage: isSearching
                        ? "magnifyingglass"
                        : "clock.arrow.trianglehead.counterclockwise.rotate.90",
                    description: Text(
                        isSearching
                            ? "No episodes match \(viewModel.searchText)."
                            : "Episodes you log will appear here."
                    )
                )
                    .listRowBackground(Color.clear)
                    .foregroundStyle(.secondary)
            } else {
                if isSearching {
                    Text("Results for “\(viewModel.searchText)”")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                ForEach(days, id: \.self) { day in
                    Section {
                        let dayEpisodes = episodesByDay[day] ?? []
                        ForEach(dayEpisodes) { episode in
                            Button {
                                viewModel.selectedEpisode = episode
                            } label: {
                                EpisodeHistoryRow(episode: episode)
                            }
                            .buttonStyle(.plain)
                            .listRowInsets(EdgeInsets(top: 5, leading: 10, bottom: 5, trailing: 10))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                        }
                        .onDelete { indexSet in
                            deleteEpisodes(at: indexSet, from: dayEpisodes)
                        }
                    } header: {
                        dayHeader(day, count: episodesByDay[day]?.count ?? 0, itemName: "episode")
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .searchable(text: $viewModel.searchText, prompt: "Search episodes…")
        .autocorrectionDisabled()
        .sheet(item: $viewModel.selectedEpisode) { episode in
            episodeSheet(for: episode)
        }
    }

    private func dayHeader(_ day: Date, count: Int, itemName: String) -> some View {
        HStack {
            Text(day.formatted(date: .complete, time: .omitted))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.primary)
            Spacer()
            Text("\(count) \(itemName)\(count == 1 ? "" : "s")")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .textCase(nil)
    }

    private func deleteEpisodes(at indexSet: IndexSet, from dayEpisodes: [Episode]) {
        indexSet.map { dayEpisodes[$0] }.forEach(modelContext.delete)
        do {
            try modelContext.save()
        } catch {
            print("Failed to delete episode: ", error)
        }
    }

    private func deleteMeals(at indexSet: IndexSet, from dayMeals: [Meal]) {
        indexSet.map { dayMeals[$0] }.forEach(modelContext.delete)
        do {
            try modelContext.save()
        } catch {
            print("Failed to delete meal: ", error)
        }
    }

    private func prepareEpisodeExport() {
        do {
            exportDocument = try HistoryCSVDocument.exporting(episodes: episodes)
            exportFilename = "Digesti-Episodes-\(shortDateTimeFilename())"
            showingCSVExporter = true
        } catch {
            presentHistoryAlert(title: "Unable to Export Episodes", message: error.localizedDescription)
        }
    }

    private func prepareMealExport() {
        do {
            exportDocument = try HistoryCSVDocument.exporting(meals: meals)
            exportFilename = "Digesti-Meals-\(shortDateTimeFilename())"
            showingCSVExporter = true
        } catch {
            presentHistoryAlert(title: "Unable to Export Meals", message: error.localizedDescription)
        }
    }

    private func shortDateTimeFilename() -> String {
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short

        return formatter.string(from: .now)
            .components(separatedBy: CharacterSet.alphanumerics.inverted)
            .filter { !$0.isEmpty }
            .joined(separator: "-")
    }

    private func importCSV(_ result: Result<URL, Error>) {
        switch result {
        case .failure(let error):
            guard !isCancellation(error) else { return }
            presentHistoryAlert(title: "Unable to Import History", message: error.localizedDescription)
        case .success(let url):
            importCSV(from: url)
        }
    }

    private func importCSV(from url: URL) {
        let hasSecurityScope = url.startAccessingSecurityScopedResource()
        defer {
            if hasSecurityScope {
                url.stopAccessingSecurityScopedResource()
            }
        }

        do {
            let data = try Data(contentsOf: url)
            guard let csv = String(data: data, encoding: .utf8) else {
                throw CocoaError(.fileReadInapplicableStringEncoding)
            }

            switch try HistoryCSVDocument.parse(csv) {
            case .episodes(let records):
                importEpisodes(records)
            case .meals(let records):
                importMeals(records)
            }
        } catch {
            presentHistoryAlert(title: "Unable to Import History", message: error.localizedDescription)
        }
    }

    private func importEpisodes(_ records: [EpisodeCSVRecord]) {
        var knownRecords = episodes.map { EpisodeCSVRecord(episode: $0) }
        let newRecords = records.filter { record in
            guard !knownRecords.contains(where: { $0.isEquivalent(to: record) }) else {
                return false
            }
            knownRecords.append(record)
            return true
        }
        let newEpisodes = newRecords.map { $0.makeEpisode() }
        for episode in newEpisodes {
            modelContext.insert(episode)
        }

        do {
            try modelContext.save()
        } catch {
            for episode in newEpisodes {
                modelContext.delete(episode)
            }
            presentHistoryAlert(title: "Unable to Import History", message: error.localizedDescription)
            return
        }

        presentImportResult(
            importedCount: newRecords.count,
            skippedCount: records.count - newRecords.count,
            itemName: "episode"
        )
    }

    private func importMeals(_ records: [MealCSVRecord]) {
        var knownRecords = meals.map { MealCSVRecord(meal: $0) }
        let newRecords = records.filter { record in
            guard !knownRecords.contains(where: { $0.isEquivalent(to: record) }) else {
                return false
            }
            knownRecords.append(record)
            return true
        }
        let newMeals = newRecords.map { $0.makeMeal() }
        for meal in newMeals {
            modelContext.insert(meal)
        }

        do {
            try modelContext.save()
        } catch {
            for meal in newMeals {
                modelContext.delete(meal)
            }
            presentHistoryAlert(title: "Unable to Import History", message: error.localizedDescription)
            return
        }

        presentImportResult(
            importedCount: newRecords.count,
            skippedCount: records.count - newRecords.count,
            itemName: "meal"
        )
    }

    private func presentImportResult(importedCount: Int, skippedCount: Int, itemName: String) {
        let importedLabel = "\(itemName)\(importedCount == 1 ? "" : "s")"
        let skippedLabel = "\(itemName)\(skippedCount == 1 ? "" : "s")"
        let message = skippedCount > 0
            ? "Imported \(importedCount) \(importedLabel). Skipped \(skippedCount) duplicate \(skippedLabel)."
            : "Imported \(importedCount) \(importedLabel)."
        presentHistoryAlert(title: "Import Complete", message: message)
    }

    private func presentHistoryAlert(title: String, message: String) {
        historyAlertTitle = title
        historyAlertMessage = message
        showingHistoryAlert = true
    }

    private func isCancellation(_ error: Error) -> Bool {
        error is CancellationError || (error as? CocoaError)?.code == .userCancelled
    }

    private func episodeSheet(for episode: Episode) -> some View {
        EpisodeHistorySheet(episode: episode)
    }

    private var mealView: some View {
        List {
            historyHeader
                .listRowInsets(EdgeInsets())
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

            historySelector
                .listRowInsets(EdgeInsets(top: 0, leading: 10, bottom: 8, trailing: 10))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)

            let filteredMeals = viewModel.filteredMeals(from: meals)
            let isSearching = !viewModel.searchText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
            let mealsByDay = Dictionary(grouping: filteredMeals) {
                Calendar.current.startOfDay(for: $0.date)
            }
            let days = mealsByDay.keys.sorted(by: >)

            if filteredMeals.isEmpty {
                ContentUnavailableView(
                    isSearching ? "No results" : "No meals",
                    systemImage: isSearching
                        ? "magnifyingglass"
                        : "clock.arrow.trianglehead.counterclockwise.rotate.90",
                    description: Text(
                        isSearching
                            ? "No meals match \(viewModel.searchText)."
                            : "Meals you log will appear here."
                    )
                )
                    .listRowBackground(Color.clear)
                    .foregroundStyle(.secondary)
            } else {
                if isSearching {
                    Text("Results for “\(viewModel.searchText)”")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                ForEach(days, id: \.self) { day in
                    let dayMeals = mealsByDay[day] ?? []
                    Section {
                        ForEach(dayMeals) { meal in
                            Button {
                                viewModel.selectedMeal = meal
                            } label: {
                                MealHistoryRow(meal: meal)
                            }
                            .buttonStyle(.plain)
                            .listRowInsets(EdgeInsets(top: 5, leading: 10, bottom: 5, trailing: 10))
                            .listRowBackground(Color.clear)
                            .listRowSeparator(.hidden)
                        }
                        .onDelete { indexSet in
                            deleteMeals(at: indexSet, from: dayMeals)
                        }
                    } header: {
                        dayHeader(day, count: dayMeals.count, itemName: "meal")
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .scrollContentBackground(.hidden)
        .searchable(text: $viewModel.searchText, prompt: "Search meals…")
        .autocorrectionDisabled()
        .sheet(item: $viewModel.selectedMeal) { meal in
            MealEditorSheet(meal: meal)
        }
    }

    private var historySelector: some View {
        Picker("History Type", selection: $navigationManager.activeHistory) {
            ForEach(NavigationManager.HistoryType.allCases) { type in
                Text(type.rawValue).tag(type)
            }
        }
        .pickerStyle(.segmented)
    }
}

private struct EpisodeHistoryRow: View {
    let episode: Episode

    private var intensityColor: Color {
        getColor(for: episode.intensity)
    }

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "waveform.path.ecg")
                .font(.headline)
                .foregroundStyle(.accent)
                .frame(width: 42, height: 42)
                .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 13))

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(episode.onset.formatted(date: .omitted, time: .shortened))
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Spacer(minLength: 4)

                    Text("Intensity \(episode.intensity)/5")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(intensityColor)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(intensityColor.opacity(0.14), in: Capsule())
                }

                Label("Stress \(episode.stress)/5", systemImage: "brain.head.profile")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)

                Label(
                    "Bowel movement at \(episode.movement.formatted(date: .omitted, time: .shortened))",
                    systemImage: "toilet.fill"
                )
                .font(.caption)
                .foregroundStyle(.secondary)

                if episode.bloating {
                    Label("Bloating", systemImage: "balloon.fill")
                        .font(.caption.weight(.medium))
                        .foregroundStyle(.accent)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
        .contentShape(RoundedRectangle(cornerRadius: 18))
    }
}

private struct MealHistoryRow: View {
    let meal: Meal

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Image(systemName: "fork.knife")
                .font(.headline)
                .foregroundStyle(.accent)
                .frame(width: 42, height: 42)
                .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 13))

            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Text(meal.date.formatted(date: .omitted, time: .shortened))
                        .font(.headline)
                        .foregroundStyle(.primary)

                    Spacer(minLength: 4)

                    Text("\(meal.foods.count) food\(meal.foods.count == 1 ? "" : "s")")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(.accent)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 5)
                        .background(Color.accentColor.opacity(0.12), in: Capsule())
                }

                if meal.foods.isEmpty {
                    Text("No foods recorded")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                } else {
                    Text(meal.foods.map(\.name).joined(separator: " · "))
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .lineLimit(2)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(14)
        .background(Color(.secondarySystemGroupedBackground), in: RoundedRectangle(cornerRadius: 18))
        .contentShape(RoundedRectangle(cornerRadius: 18))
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
