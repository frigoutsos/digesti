//
//  EpisodeView.swift
//
//  This file creates a view that displays information of an episode.
import SwiftUI

struct EpisodeView: View {
    // Take in an Episode object to display in this view
    let episodeToView: Episode

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                EpisodeTimingCard(episodeToView: episodeToView)
                EpisodeSymptomsCard(episodeToView: episodeToView)
                EpisodeStoolCard(episodeToView: episodeToView)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 12)
            .frame(maxWidth: 560)
            .frame(maxWidth: .infinity)
        }
        .scrollIndicators(.hidden)
        .background(Color(.systemGroupedBackground))
    }
}
