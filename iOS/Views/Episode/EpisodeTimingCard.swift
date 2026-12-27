//
//  EpisodeTimingCard.swift
//
//  Card to group all the timing-related metrics entered by the user.
//
import SwiftUI

struct EpisodeTimingCard: View {
    let episodeToView: Episode
    
    var body: some View {
        episodeInfoCard(title: "Timeline", icon: "calendar") {
            episodeValueRow(
                title: "Symptom onset",
                icon: "waveform.path.ecg",
                value: episodeToView.onset.formatted(date: .abbreviated, time: .shortened)
            )

            Divider()

            episodeValueRow(
                title: "Bowel movement",
                icon: "clock",
                value: episodeToView.movement.formatted(date: .abbreviated, time: .shortened)
            )
        }
    }
}
