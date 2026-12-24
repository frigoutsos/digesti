//
//  TrendsCardView.swift
//
//  Displays average symptom scores for the selected time window, with
//  trend arrows comparing to all-time averages.
//
import SwiftUI

struct TrendsCardView: View {
    let currentEpisodes: [Episode]
    let allTimeEpisodes: [Episode]
    let range: InsightsRange

    private var current: SymptomAverages? { computeAverages(for: currentEpisodes) }
    private var allTime: SymptomAverages? { computeAverages(for: allTimeEpisodes) }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            Label {
                Text("Averages (\(range.rawValue))")
                    .foregroundStyle(.primary)
            } icon: {
                Image(systemName: "chart.line.uptrend.xyaxis")
                    .foregroundStyle(.accent)
            }
            .font(.headline)

            Text("Arrows compare this range with all-time averages.")
                .font(.caption)
                .foregroundStyle(.secondary)

            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text("\(currentEpisodes.count)")
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                Text("episode\(currentEpisodes.count == 1 ? "" : "s")")
                    .font(.title3)
                    .foregroundStyle(.secondary)
            }

            Divider()

            if let avg = current {
                VStack(spacing: 10) {
                    metricRow(
                        icon: "speedometer",
                        label: "Intensity",
                        value: avg.intensity,
                        baselineValue: allTime?.intensity
                    )
                    metricRow(
                        icon: "figure.mind.and.body",
                        label: "Stress",
                        value: avg.stress,
                        baselineValue: allTime?.stress
                    )
                    metricRow(
                        icon: "toilet.fill",
                        label: "Consistency",
                        value: avg.stoolConsistency,
                        scaleMaximum: 7,
                        baselineValue: allTime?.stoolConsistency
                    )
                    metricRow(
                        icon: "exclamationmark.circle",
                        label: "Urgency",
                        value: avg.stoolUrgency,
                        baselineValue: allTime?.stoolUrgency
                    )
                    metricRow(
                        icon: "figure.run",
                        label: "Effort",
                        value: avg.stoolEffort,
                        baselineValue: allTime?.stoolEffort
                    )
                    bloatingRow(rate: avg.bloatingRate, baselineRate: allTime?.bloatingRate)
                }
            }
        }
        .padding()
        .background(Color(.secondarySystemGroupedBackground))
        .clipShape(RoundedRectangle(cornerRadius: 20))
    }

    @ViewBuilder
    private func metricRow(
        icon: String,
        label: String,
        value: Double,
        scaleMaximum: Int = 5,
        baselineValue: Double?
    ) -> some View {
        HStack(spacing: 8) {
            Image(systemName: icon)
                .foregroundStyle(.accent)
                .frame(width: 16, alignment: .center)

            Text(label)
                .fontWeight(.semibold)

            Spacer()

            Text(String(format: "%.1f/%d", value, scaleMaximum))
                .foregroundStyle(.secondary)

            if let baselineValue {
                trendArrow(current: value, baseline: baselineValue)
            }
        }
        .font(.subheadline)
    }

    @ViewBuilder
    private func bloatingRow(rate: Double, baselineRate: Double?) -> some View {
        HStack(spacing: 8) {
            Image(systemName: "balloon.fill")
                .foregroundStyle(.accent)
                .frame(width: 16, alignment: .center)

            Text("Bloating rate")
                .fontWeight(.semibold)

            Spacer()

            Text(String(format: "%.0f%%", rate * 100))
                .foregroundStyle(.secondary)

            if let baselineRate {
                trendArrow(current: rate, baseline: baselineRate, lowerIsBetter: true)
            }
        }
        .font(.subheadline)
    }

    // Arrow that indicates whether the metric improved or worsened.
    // By default, lower is better for symptom scores.
    @ViewBuilder
    private func trendArrow(
        current: Double,
        baseline: Double,
        lowerIsBetter: Bool = true
    ) -> some View {
        let delta = current - baseline
        let threshold = 0.25  // ignore tiny differences

        if abs(delta) < threshold {
            Image(systemName: "minus")
                .foregroundStyle(.secondary)
        } else {
            let improved = lowerIsBetter ? delta < 0 : delta > 0
            Image(systemName: delta < 0 ? "arrow.down" : "arrow.up")
                .foregroundStyle(improved ? .green : .red)
        }
    }
}
