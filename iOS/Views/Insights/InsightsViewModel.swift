//
//  InsightsViewModel.swift
//
//  ViewModel to handle insights-related calculations.
//
import SwiftUI

@Observable
class InsightsViewModel {
    static let maximumPinnedRanges = 3

    private static let pinnedRangesKey = "pinnedInsightsRanges"
    private static let defaultPinnedRanges: [InsightsRange] = [
        .oneMonth,
        .threeMonths,
        .allTime
    ]

    private let defaults: UserDefaults

    // Hold an object of our HealthKit service
    let healthKit = HealthKitService.shared
    private(set) var pinnedRanges: [InsightsRange]
    var selectedRange: InsightsRange

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults

        let savedRanges = defaults.stringArray(forKey: Self.pinnedRangesKey)?
            .compactMap(InsightsRange.init(rawValue:))
        let savedSet = Set(savedRanges ?? [])
        let availableRanges = InsightsRange.allCases.filter { savedSet.contains($0) }
        var ranges = Array(availableRanges.prefix(Self.maximumPinnedRanges))
        if ranges.isEmpty {
            ranges = Self.defaultPinnedRanges
        }

        self.pinnedRanges = ranges
        self.selectedRange = ranges.first ?? .oneMonth
        defaults.set(ranges.map(\.rawValue), forKey: Self.pinnedRangesKey)
    }

    func togglePinned(_ range: InsightsRange) {
        if pinnedRanges.contains(range) {
            guard pinnedRanges.count > 1 else { return }
            pinnedRanges.removeAll { $0 == range }
            if selectedRange == range, let firstRange = pinnedRanges.first {
                selectedRange = firstRange
            }
        } else {
            guard pinnedRanges.count < Self.maximumPinnedRanges else { return }
            pinnedRanges.append(range)
            pinnedRanges.sort { $0.allCasesIndex < $1.allCasesIndex }
        }
        savePinnedRanges()
    }
    
    // Episodes that fall within the selected time window
    func episodesInRange(from episodes: [Episode]) -> [Episode] {
        guard let cutoff = selectedRange.cutoff else { return episodes }
        return episodes.filter { $0.onset >= cutoff }
    }

    // Meals that fall within the selected time window
    func mealsInRange(from meals: [Meal]) -> [Meal] {
        guard let cutoff = selectedRange.cutoff else { return meals }
        return meals.filter { $0.date >= cutoff }
    }

    private func savePinnedRanges() {
        defaults.set(pinnedRanges.map(\.rawValue), forKey: Self.pinnedRangesKey)
    }
}

// Time range options for the insights page
enum InsightsRange: String, CaseIterable, Identifiable {
    case oneWeek = "1 Week"
    case oneMonth = "1 Month"
    case threeMonths = "3 Months"
    case sixMonths = "6 Months"
    case oneYear = "1 Year"
    case yearToDate = "Year to Date"
    case allTime = "All Time"

    var id: Self { self }

    fileprivate var allCasesIndex: Int {
        Self.allCases.firstIndex(of: self) ?? 0
    }

    var cutoff: Date? {
        let calendar = Calendar.current
        switch self {
        case .oneWeek:
            return calendar.date(byAdding: .weekOfYear, value: -1, to: .now)
        case .oneMonth:
            return calendar.date(byAdding: .month, value: -1, to: .now)
        case .threeMonths:
            return calendar.date(byAdding: .month, value: -3, to: .now)
        case .sixMonths:
            return calendar.date(byAdding: .month, value: -6, to: .now)
        case .oneYear:
            return calendar.date(byAdding: .year, value: -1, to: .now)
        case .yearToDate:
            let currentYear = calendar.component(.year, from: .now)
            return calendar.date(from: DateComponents(year: currentYear, month: 1, day: 1))
        case .allTime:
            return nil
        }
    }
}
