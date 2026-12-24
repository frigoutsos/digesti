//
//  Episode.swift
//
//  This is the SwiftUI data model that represents all episode objects.
//
import SwiftUI
import SwiftData

@Model
final class Episode {
    // Fields of an episode
    var onset: Date = Date.now
    var movement: Date = Date.now
    var intensity: Int = 3
    var stress: Int = 3
    var bloating: Bool = false
    var stoolConsistency: Int = 4
    var stoolUrgency: Int = 3
    var stoolEffort: Int = 3
    
    // Assign data to each field in the initializer
    init(
        onset: Date,
        movement: Date,
        intensity: Int,
        stress: Int,
        bloating: Bool,
        stoolConsistency: Int,
        stoolUrgency: Int,
        stoolEffort: Int
    ) {
        self.onset = onset
        self.movement = movement
        self.intensity = intensity
        self.stress = stress
        self.bloating = bloating
        self.stoolConsistency = stoolConsistency
        self.stoolUrgency = stoolUrgency
        self.stoolEffort = stoolEffort
    }
    
    // Extend episode using Bristol Stool Types
    var bristolType: BristolStoolType {
        .from(consistency: Double(stoolConsistency))
    }
}
