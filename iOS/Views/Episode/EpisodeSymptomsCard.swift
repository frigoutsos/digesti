//
//  EpisodeSymptomsCard.swift
//
//  Card to group all the miscellaneous metrics entered by the user.
//
import SwiftUI

struct EpisodeSymptomsCard: View {
    let episodeToView: Episode
    
    var body: some View {
        episodeInfoCard(title: "Symptoms", icon: "heart.text.square") {
            episodeScaleRow(
                title: "Intensity",
                icon: "speedometer",
                value: episodeToView.intensity
            )

            Divider()

            episodeScaleRow(
                title: "Stress",
                icon: "brain.head.profile",
                value: episodeToView.stress
            )

            Divider()

            episodeValueRow(
                title: "Bloating",
                icon: "balloon.fill",
                value: episodeToView.bloating ? "Yes" : "No",
                tint: episodeToView.bloating ? .orange : .green
            )
        }
    }
}
