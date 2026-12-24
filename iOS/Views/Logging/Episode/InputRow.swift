//
//  InputRow.swift
//
//  Describes a row used in the input of an episode.
//
import SwiftUI

struct InputRow<Content: View>: View {
    let rowIcon: String
    let rowTitle: String
    let thisStep: LoggingStep
    let currentStep: LoggingStep
    let visitedSteps: Set<LoggingStep>

    private var isExpanded: Bool { currentStep == thisStep }
    private var isCompleted: Bool { visitedSteps.contains(thisStep) && !isExpanded }

    // Take in content for display inside the row
    @ViewBuilder let rowContent: Content
    
    var body: some View {
        VStack(alignment: .leading) {
            HStack(spacing: 12) {
                Image(systemName: isCompleted ? "checkmark.circle.fill" : rowIcon)
                    .frame(width: 24, alignment: .center)

                Text(rowTitle)
                    .font(.headline)

                Spacer()

                Image(systemName: isExpanded ? "chevron.up" : "chevron.down")
                    .frame(width: 16, alignment: .center)
            }
            .padding(.horizontal)
            .padding(.vertical, 20)
            .foregroundStyle(isExpanded || isCompleted ? .accent : .primary)
            .accessibilityAddTraits(.isHeader)

            if (isExpanded) {
                rowContent
                    .padding()
                    .background(.accent.opacity(0.15))
                    .clipShape(RoundedRectangle(cornerRadius: 16))
            }
        }
        .padding(.horizontal)
    }
}
