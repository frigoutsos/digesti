//
//  TriggersCardView.swift
//
//  Ranks foods by a composite symptom impact score, only counting meals
//  eaten within 48 hours before each episode.
//
import SwiftUI

struct TriggersCardView: View {
    let episodes: [Episode]
    let meals: [Meal]

    // Whether the detail rows are expanded
    @State private var expanded: Set<String> = []

    private var impacts: [FoodImpact] {
        computeFoodImpacts(episodes: episodes, meals: meals)
    }

    var body: some View {
        insightCard(
            title: "Trigger foods",
            icon: "fork.knife.circle.fill",
            caption: "Foods logged within 48 hours before an episode, ranked by symptom impact."
        ) {
            if impacts.isEmpty {
                emptyState("Not enough data yet. Log meals before episodes to see trigger analysis.")
            } else {
                VStack(spacing: 8) {
                    ForEach(Array(impacts.enumerated()), id: \.element.id) { index, impact in
                        foodRow(impact: impact, rank: index + 1)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func foodRow(impact: FoodImpact, rank: Int) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            DisclosureGroup(isExpanded: Binding(
                get: { expanded.contains(impact.id) },
                set: { isExpanded in
                    if isExpanded {
                        expanded.insert(impact.id)
                    } else {
                        expanded.remove(impact.id)
                    }
                }
            )) {
                VStack(spacing: 4) {
                    detailMetric(label: "Intensity", value: impact.avgIntensity, maximum: 5)
                    detailMetric(label: "Consistency", value: impact.avgConsistency, maximum: 7)
                    detailMetric(label: "Urgency", value: impact.avgUrgency, maximum: 5)
                    detailMetric(label: "Effort", value: impact.avgEffort, maximum: 5)

                    HStack {
                        Text("Bloating rate")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Text(String(format: "%.0f%%", impact.bloatingRate * 100))
                            .fontWeight(.semibold)
                    }
                    .font(.caption)
                }
                .padding(.leading, 34)
                .padding(.top, 2)
            } label: {
                HStack(spacing: 10) {
                    Text("\(rank)")
                        .font(.caption.bold())
                        .foregroundStyle(.white)
                        .frame(width: 24, height: 24)
                        .background(rankColor(rank: rank))
                        .clipShape(Circle())

                    Text(impact.food.name)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundStyle(.primary)

                    Spacer()

                    // Composite score pill
                    Text(String(format: "%.1f / 5", impact.compositeScore))
                        .font(.caption.bold())
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(scoreColor(impact.compositeScore).opacity(0.2))
                        .foregroundStyle(scoreColor(impact.compositeScore))
                        .clipShape(Capsule())

                    Text("\(impact.episodeCount) ep\(impact.episodeCount == 1 ? "" : "s")")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
        }

        if rank < impacts.count {
            Divider().padding(.leading, 34)
        }
    }

    @ViewBuilder
    private func detailMetric(label: String, value: Double, maximum: Int) -> some View {
        HStack {
            Text(label)
                .foregroundStyle(.secondary)
            Spacer()
            Text(String(format: "%.1f / %d", value, maximum))
                .fontWeight(.semibold)
        }
        .font(.caption)
    }

    private func rankColor(rank: Int) -> Color {
        switch rank {
        case 1:  return .red
        case 2:  return .orange
        case 3:  return .yellow
        default: return Color(.systemGray3)
        }
    }

    private func scoreColor(_ score: Double) -> Color {
        switch score {
        case 4...:  return .red
        case 3...:  return .orange
        case 2...:  return .yellow
        default:    return .green
        }
    }
}
