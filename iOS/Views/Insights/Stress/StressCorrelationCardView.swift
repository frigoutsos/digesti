//
//  StressCorrelationCardView.swift
//
//  Scatter plot of stress vs a chosen symptom metric, with a least-squares trend line and Pearson r label.
//
import SwiftUI
import Charts

struct StressCorrelationCardView: View {
    // Take in a list of episodes for which we display correlation statistics
    let episodes: [Episode]
    let range: InsightsRange

    // State to keep track of our ViewModel object
    @State private var viewModel = StressCorrelationCardViewModel()
    
    var body: some View {
        insightCard(
            title: "Stress vs symptoms (\(range.rawValue))",
            icon: "brain.head.profile",
            caption: "Each dot represents one episode; the line shows the overall relationship."
        ) {
            // Symptom picker
            Picker("Symptom", selection: $viewModel.selectedSymptom) {
                ForEach(StressSymptom.allCases) { s in
                    Text(s.rawValue).tag(s)
                }
            }
            .pickerStyle(.segmented)

            if episodes.count < 3 {
                emptyState("Log at least 3 episodes to see the stress correlation chart.")
            } else {
                Chart {
                    // Scatter points
                    ForEach(Array(viewModel.getPoints(from: episodes).enumerated()), id: \.offset) { _, p in
                        PointMark(
                            x: .value("Stress", p.stress),
                            y: .value(viewModel.selectedSymptom.rawValue, p.symptom)
                        )
                        .foregroundStyle(Color.blue.opacity(0.7))
                        .symbolSize(60)
                    }

                    // Trend line
                    if let trend = viewModel.getTrendline(from: viewModel.getPoints(from: episodes)) {
                        let xMin = 1.0, xMax = 5.0
                        let yMaxBound = viewModel.selectedSymptom.maximumValue + 0.5
                        let yMin = min(yMaxBound, max(0.5, trend.slope * xMin + trend.intercept))
                        let yMax = min(yMaxBound, max(0.5, trend.slope * xMax + trend.intercept))
                        LineMark(
                            x: .value("Stress", xMin),
                            y: .value(viewModel.selectedSymptom.rawValue, yMin)
                        )
                        LineMark(
                            x: .value("Stress", xMax),
                            y: .value(viewModel.selectedSymptom.rawValue, yMax)
                        )
                    }
                }
                .chartXScale(domain: 0.5...5.5)
                .chartYScale(domain: 0.5...(viewModel.selectedSymptom.maximumValue + 0.5))
                .chartXAxisLabel("Stress (1–5)")
                .chartYAxisLabel(
                    "\(viewModel.selectedSymptom.rawValue) (1–\(Int(viewModel.selectedSymptom.maximumValue)))"
                )
                .frame(height: 220)

                // Correlation summary
                if !viewModel.getCorrelationLabel(from: viewModel.getPoints(from: episodes)).isEmpty {
                    Text(viewModel.getCorrelationLabel(from: viewModel.getPoints(from: episodes)))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.leading)
                        .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }
}
