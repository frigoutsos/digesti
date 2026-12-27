//
//  EpisodeCardHelper.swift
//
//  Defines custom helper methods for use in Episode cards.
//
import SwiftUI

// Get color ranks low values as good (since the metrics we track are mostly negative)
func getColor(for value: Int, reversed: Bool = false) -> Color {
    guard value >= 1 && value <= 5 else { return Color.primary }
    
    if (value < 2) {
        return reversed ? Color.red : Color.green
    } else if (value < 5) {
        return Color.yellow
    } else {
        return reversed ? Color.green : Color.red
    }
}

func getEmoji(for value: Int) -> String {
    guard value >= 1 && value <= 5 else { return "" }
    
    return EmojiType.allCases[value - 1].rawValue
}

@ViewBuilder
func episodeInfoCard<Content: View>(
    title: String,
    icon: String,
    @ViewBuilder content: () -> Content
) -> some View {
    VStack(alignment: .leading, spacing: 16) {
        Label(title, systemImage: icon)
            .font(.headline)
            .foregroundStyle(.primary)
            .labelStyle(EpisodeCardLabelStyle())

        content()
    }
    .padding(18)
    .frame(maxWidth: .infinity, alignment: .leading)
    .background(
        Color(.secondarySystemGroupedBackground),
        in: RoundedRectangle(cornerRadius: 22)
    )
    .overlay {
        RoundedRectangle(cornerRadius: 22)
            .stroke(Color.primary.opacity(0.05), lineWidth: 1)
    }
}

func episodeValueRow(
    title: String,
    icon: String,
    value: String,
    tint: Color = .accentColor
) -> some View {
    HStack(spacing: 12) {
        Image(systemName: icon)
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(tint)
            .frame(width: 38, height: 38)
            .background(tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 12))

        Text(title)
            .font(.subheadline.weight(.medium))

        Spacer(minLength: 8)

        Text(value)
            .font(.subheadline)
            .foregroundStyle(.secondary)
            .multilineTextAlignment(.trailing)
    }
}

func episodeScaleRow(
    title: String,
    icon: String,
    value: Int,
    maximum: Int = 5
) -> some View {
    VStack(spacing: 9) {
        HStack(spacing: 10) {
            Label(title, systemImage: icon)
                .font(.subheadline.weight(.medium))

            Spacer()

            Text(getEmoji(for: value))
                .font(.body)

            Text("\(value)/\(maximum)")
                .font(.subheadline.weight(.semibold).monospacedDigit())
                .foregroundStyle(.secondary)
        }

        ProgressView(value: Double(value), total: Double(maximum))
            .tint(getColor(for: value))
    }
}

private struct EpisodeCardLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 10) {
            configuration.icon
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.accent)
                .frame(width: 34, height: 34)
                .background(Color.accentColor.opacity(0.12), in: RoundedRectangle(cornerRadius: 11))

            configuration.title
        }
    }
}
