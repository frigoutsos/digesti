//
//  EpisodeStoolCard.swift
//
//  Card to group all the stool-related metrics entered by the user.
//
import SwiftUI

struct EpisodeStoolCard: View {
    let episodeToView: Episode
    
    var body: some View {
        episodeInfoCard(title: "Bowel movement", icon: "toilet.fill") {
            HStack(spacing: 12) {
                Text("\(episodeToView.stoolConsistency)")
                    .font(.title3.weight(.bold).monospacedDigit())
                    .foregroundStyle(.accent)
                    .frame(width: 44, height: 44)
                    .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 14))

                VStack(alignment: .leading, spacing: 3) {
                    Text(episodeToView.bristolType.title)
                        .font(.subheadline.weight(.semibold))
                    Text(episodeToView.bristolType.description)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                Spacer()

                Text("Bristol")
                    .font(.caption.weight(.medium))
                    .foregroundStyle(.secondary)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 6)
                    .background(Color(.tertiarySystemGroupedBackground), in: Capsule())
            }

            Divider()

            episodeScaleRow(
                title: "Urgency",
                icon: "exclamationmark.circle",
                value: episodeToView.stoolUrgency
            )

            Divider()

            episodeScaleRow(
                title: "Effort",
                icon: "figure.run",
                value: episodeToView.stoolEffort
            )
        }
    }
}
