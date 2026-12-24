//
//  LoggingView.swift
//
//  This view guides the user through logging episodes.
//
import SwiftUI
import SwiftData

struct EpisodeLoggingView: View {
    // Access the configured model context
    @Environment(\.modelContext) private var modelContext
    
    // Allow the user to click cancel and dismiss the logging flow
    @Environment(\.dismiss) private var dismiss
    
    // State to keep track of our ViewModel object
    @State private var viewModel: EpisodeLoggingViewModel

    private let isEditing: Bool

    init(episodeToEdit: Episode? = nil) {
        isEditing = episodeToEdit != nil
        _viewModel = State(initialValue: EpisodeLoggingViewModel(episodeToEdit: episodeToEdit))
    }
    
    var body: some View {
        // Change the view programatically as the user clicks through the prompts
        NavigationStack {
            ScrollViewReader { proxy in
                ScrollView {
                    stepContent
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
                .safeAreaInset(edge: .bottom, spacing: 0) {
                    stepNavigationBar
                }
                .onChange(of: viewModel.step) { _, step in
                    withAnimation(.smooth(duration: 0.35)) {
                        proxy.scrollTo(step, anchor: .top)
                    }
                }
            }
            .navigationBarTitleDisplayMode(.inline)
            .navigationTitle(isEditing ? "Edit Symptoms" : "Log Episode")
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button(role: .cancel) {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                }
                
                ToolbarItem(placement: .topBarTrailing) {
                    Button {
                        guard viewModel.hasVisitedAllSteps else {
                            viewModel.showIncompleteFlowAlert = true
                            return
                        }
                        do {
                            try viewModel.saveEpisode(modelContext: modelContext)
                            dismiss()
                        } catch {
                            print("Failed to save episode: ", error)
                        }
                    } label: {
                        Image(systemName: "checkmark")
                    }
                    // Provide user with a success haptic upon saving the episode
                    .sensoryFeedback(.success, trigger: viewModel.didSave)
                }
            }
            .alert("Review Every Section", isPresented: $viewModel.showIncompleteFlowAlert) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Please review each section before saving. Make sure all data is relevant to this episode.")
            }
        }
    }

    @ViewBuilder
    private var stepContent: some View {
        if viewModel.step == .summary {
            EpisodeView(episodeToView: viewModel.builtEpisode)
                .id(LoggingStep.summary)
        } else {
            inputStepsContent
        }
    }

    private var inputStepsContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            onsetRow
            if viewModel.step != .onset { Divider() }

            movementRow
            if viewModel.step != .movement { Divider() }

            intensityRow
            if viewModel.step != .intensity { Divider() }

            stressRow
            if viewModel.step != .stress { Divider() }

            bloatingRow
            if viewModel.step != .bloating { Divider() }

            stoolTypeRow
            if viewModel.step != .stoolType { Divider() }

            urgencyRow
            if viewModel.step != .urgency { Divider() }

            effortRow
        }
    }

    private var onsetRow: some View {
        section(icon: "calendar", title: "Symptom Onset", step: .onset) {
            DatePicker(
                "Onset",
                selection: $viewModel.input.onset,
                in: ...Date(),
                displayedComponents: [.date, .hourAndMinute]
            )
            .font(.subheadline)
            .tint(.accent)
            .datePickerStyle(.graphical)
        }
    }

    private var movementRow: some View {
        section(icon: "clock", title: "Last Bowel Movement", step: .movement) {
            DatePicker(
                "Movement",
                selection: $viewModel.input.movement,
                in: ...Date(),
                displayedComponents: [.date, .hourAndMinute]
            )
            .font(.subheadline)
            .tint(.accent)
            .datePickerStyle(.graphical)
        }
    }

    private var intensityRow: some View {
        section(icon: "speedometer", title: "Intensity", step: .intensity) {
            EmojiRow(bindingValue: $viewModel.input.intensity)
        }
    }

    private var stressRow: some View {
        section(icon: "figure.mind.and.body", title: "Stress", step: .stress) {
            EmojiRow(bindingValue: $viewModel.input.stress)
        }
    }

    private var bloatingRow: some View {
        section(icon: "balloon.fill", title: "Bloating", step: .bloating) {
            HStack(spacing: 12) {
                Button {
                    viewModel.input.bloating = true
                } label: {
                    Text("Yes")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(viewModel.input.bloating ? .red : .secondary)
                .padding(.horizontal)

                Button {
                    viewModel.input.bloating = false
                } label: {
                    Text("No")
                        .frame(maxWidth: .infinity)
                }
                .buttonStyle(.bordered)
                .tint(viewModel.input.bloating ? .secondary : .green)
                .padding(.horizontal)
            }
        }
    }

    private var stoolTypeRow: some View {
        section(icon: "toilet.fill", title: "Bristol Stool Type", step: .stoolType) {
            HStack {
                Slider(
                    value: Binding(
                        get: { Double(viewModel.input.stoolConsistency) },
                        set: { viewModel.input.stoolConsistency = Int($0.rounded()) }
                    ),
                    in: 1...7,
                    step: 1
                )
                .tint(.secondary)

                Spacer()

                Text("\(viewModel.input.stoolConsistency) / 7")
                    .font(.title3)
                    .fontWeight(.semibold)
                    .foregroundStyle(.primary)

                Spacer()

                Button {
                    viewModel.presentStoolSheet = true
                } label: {
                    Image(systemName: "info.circle")
                }
                .foregroundStyle(.accent)
                .sheet(isPresented: $viewModel.presentStoolSheet) {
                    NavigationStack {
                        VStack {
                            BristolScaleListView()
                                .navigationBarTitleDisplayMode(.inline)
                                .toolbar {
                                    ToolbarItem(placement: .topBarTrailing) {
                                        Button {
                                            viewModel.presentStoolSheet = false
                                        } label: {
                                            Image(systemName: "xmark")
                                        }
                                    }
                                }
                        }
                    }
                }
            }
        }
    }

    private var urgencyRow: some View {
        section(icon: "exclamationmark.circle", title: "Stool Urgency", step: .urgency) {
            EmojiRow(bindingValue: $viewModel.input.stoolUrgency)
        }
    }

    private var effortRow: some View {
        section(icon: "figure.run", title: "Stool Effort", step: .effort) {
            EmojiRow(bindingValue: $viewModel.input.stoolEffort)
        }
    }

    private func section<Content: View>(
        icon: String,
        title: String,
        step: LoggingStep,
        @ViewBuilder content: () -> Content
    ) -> some View {
        InputRow(
            rowIcon: icon,
            rowTitle: title,
            thisStep: step,
            currentStep: viewModel.step,
            visitedSteps: viewModel.visitedSteps
        ) {
            content()
        }
        .id(step)
    }

    private var stepNavigationBar: some View {
        VStack(spacing: 0) {
            Divider()

            HStack {
                Spacer()

                Button {
                    withAnimation(.smooth(duration: 0.35)) {
                        viewModel.goBack()
                    }
                } label: {
                    Label("Back", systemImage: "chevron.left")
                }
                .buttonStyle(.bordered)
                .disabled(viewModel.step == .onset)

                Spacer()

                Button {
                    withAnimation(.smooth(duration: 0.35)) {
                        viewModel.advanceStep()
                    }
                } label: {
                    Label("Next", systemImage: "chevron.right")
                }
                .buttonStyle(.borderedProminent)
                .disabled(viewModel.step == .summary)

                Spacer()
            }
            .padding(.horizontal)
            .padding(.vertical, 10)
        }
        .background(.regularMaterial)
    }
}

#Preview {
    EpisodeLoggingView()
}
