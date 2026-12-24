//
//  EpisodeLoggingViewModel.swift
//
//  ViewModel to handle calculations related to episode logging.
//
import SwiftUI
import SwiftData

@Observable
class EpisodeLoggingViewModel {
    // Track which step the user is on
    var step: LoggingStep = .onset

    // Track sections the user has reviewed, independently of their default values.
    var visitedSteps: Set<LoggingStep> = [.onset]
    
    // Track the user's input as they go through the screen
    var input: EpisodeInput = EpisodeInput()
    
    // Track if we saved a user's episode yet
    var didSave: Bool = false
    
    // Keep track if the user wants the Bristol stool reference sheet
    var presentStoolSheet: Bool = false
    var showIncompleteFlowAlert = false

    private let episodeToEdit: Episode?

    init(episodeToEdit: Episode? = nil) {
        self.episodeToEdit = episodeToEdit
        if let episodeToEdit {
            input = EpisodeInput(
                onset: episodeToEdit.onset,
                movement: episodeToEdit.movement,
                intensity: episodeToEdit.intensity,
                stress: episodeToEdit.stress,
                bloating: episodeToEdit.bloating,
                stoolConsistency: episodeToEdit.stoolConsistency,
                stoolUrgency: episodeToEdit.stoolUrgency,
                stoolEffort: episodeToEdit.stoolEffort
            )
        }
    }
    
    // Computed property to build the episode on-the-fly
    var builtEpisode: Episode {
        Episode(
            onset: input.onset,
            movement: input.movement,
            intensity: input.intensity,
            stress: input.stress,
            bloating: input.bloating,
            stoolConsistency: Int(input.stoolConsistency),
            stoolUrgency: input.stoolUrgency,
            stoolEffort: input.stoolEffort
        )
    }

    var firstUnvisitedStep: LoggingStep? {
        LoggingStep.inputSteps.first { !visitedSteps.contains($0) }
    }

    var hasVisitedAllSteps: Bool {
        firstUnvisitedStep == nil
    }

    func advanceStep() {
        guard let nextStep = step.next else { return }
        step = nextStep
        if nextStep != .summary {
            visitedSteps.insert(nextStep)
        }
    }

    func goBack() {
        guard let previousStep = step.prev else { return }
        step = previousStep
    }
    
    // Function to save a episode when the user is done with the input flow
    func saveEpisode(modelContext: ModelContext) throws {
        guard !didSave else { return }
        
        if let episodeToEdit {
            episodeToEdit.onset = input.onset
            episodeToEdit.movement = input.movement
            episodeToEdit.intensity = input.intensity
            episodeToEdit.stress = input.stress
            episodeToEdit.bloating = input.bloating
            episodeToEdit.stoolConsistency = input.stoolConsistency
            episodeToEdit.stoolUrgency = input.stoolUrgency
            episodeToEdit.stoolEffort = input.stoolEffort
        } else {
            modelContext.insert(builtEpisode)
        }
        try modelContext.save()
        didSave = true
    }
}

enum LoggingStep: Int, CaseIterable {
    case onset
    case movement
    case intensity
    case stress
    case bloating
    case stoolType
    case urgency
    case effort
    case summary

    static var inputSteps: [LoggingStep] {
        allCases.filter { $0 != .summary }
    }
    
    var next: LoggingStep? {
        LoggingStep(rawValue: rawValue + 1)
    }
    
    var prev: LoggingStep? {
        LoggingStep(rawValue: rawValue - 1)
    }
}
