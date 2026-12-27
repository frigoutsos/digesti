import Foundation
import SwiftUI
import UniformTypeIdentifiers

struct HistoryCSVDocument: FileDocument {
    static let readableContentTypes: [UTType] = [.commaSeparatedText]
    static let writableContentTypes: [UTType] = [.commaSeparatedText]

    private static let episodeColumns = [
        "onset",
        "movement",
        "intensity",
        "stress",
        "bloating",
        "stoolConsistency",
        "stoolUrgency",
        "stoolEffort"
    ]
    private static let mealColumns = ["date", "foods"]

    let csv: String

    init(csv: String) {
        self.csv = csv
    }

    init(configuration: ReadConfiguration) throws {
        guard
            let data = configuration.file.regularFileContents,
            let csv = String(data: data, encoding: .utf8)
        else {
            throw HistoryCSVError.invalidEncoding
        }
        self.csv = csv
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: Data(csv.utf8))
    }

    static func exporting(episodes: [Episode]) throws -> HistoryCSVDocument {
        let rows = try episodes.map { try episodeRow(for: EpisodeCSVRecord(episode: $0)) }
        return HistoryCSVDocument(csv: csvString(columns: episodeColumns, rows: rows))
    }

    static func exporting(meals: [Meal]) throws -> HistoryCSVDocument {
        let rows = try meals.map { try mealRow(for: MealCSVRecord(meal: $0)) }
        return HistoryCSVDocument(csv: csvString(columns: mealColumns, rows: rows))
    }

    static func parse(_ csv: String) throws -> ImportedHistoryCSV {
        let cleanedCSV = csv
            .replacingOccurrences(of: "\u{FEFF}", with: "")
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        let rows = try parseRows(cleanedCSV)
        let header = rows.first?.map {
            $0.trimmingCharacters(in: .whitespacesAndNewlines)
        } ?? []
        let dataRows = rows.dropFirst().filter { $0.contains { !$0.isEmpty } }

        guard header == episodeColumns || header == mealColumns else {
            throw HistoryCSVError.invalidHeader
        }
        guard !dataRows.isEmpty else {
            throw HistoryCSVError.noRecords
        }

        if header == episodeColumns {
            return .episodes(try dataRows.enumerated().map { index, fields in
                let row = index + 2
                guard fields.count == episodeColumns.count else {
                    throw HistoryCSVError.invalidRow(row: row)
                }

                guard
                    let onset = parseDate(fields[0]),
                    let movement = parseDate(fields[1]),
                    let intensity = Int(fields[2]), (1...5).contains(intensity),
                    let stress = Int(fields[3]), (1...5).contains(stress),
                    let stoolConsistency = Int(fields[5]), (1...7).contains(stoolConsistency),
                    let stoolUrgency = Int(fields[6]), (1...5).contains(stoolUrgency),
                    let stoolEffort = Int(fields[7]), (1...5).contains(stoolEffort)
                else {
                    throw HistoryCSVError.invalidField(row: row, name: "episode value")
                }

                let bloating: Bool
                switch fields[4] {
                case "true": bloating = true
                case "false": bloating = false
                default: throw HistoryCSVError.invalidField(row: row, name: "bloating")
                }

                return EpisodeCSVRecord(
                    onset: onset,
                    movement: movement,
                    intensity: intensity,
                    stress: stress,
                    bloating: bloating,
                    stoolConsistency: stoolConsistency,
                    stoolUrgency: stoolUrgency,
                    stoolEffort: stoolEffort
                )
            })
        }

        if header == mealColumns {
            return .meals(try dataRows.enumerated().map { index, fields in
                let row = index + 2
                guard fields.count == mealColumns.count, let date = parseDate(fields[0]) else {
                    throw HistoryCSVError.invalidRow(row: row)
                }

                let foods: [Food]
                do {
                    foods = try JSONDecoder().decode([Food].self, from: Data(fields[1].utf8))
                } catch {
                    throw HistoryCSVError.invalidField(row: row, name: "foods")
                }

                return MealCSVRecord(date: date, foods: foods)
            })
        }

        throw HistoryCSVError.invalidHeader
    }

    private static func csvString(columns: [String], rows: [String]) -> String {
        ([columns.joined(separator: ",")] + rows).joined(separator: "\r\n") + "\r\n"
    }

    private static func episodeRow(for record: EpisodeCSVRecord) throws -> String {
        [
            formatDate(record.onset),
            formatDate(record.movement),
            String(record.intensity),
            String(record.stress),
            record.bloating ? "true" : "false",
            String(record.stoolConsistency),
            String(record.stoolUrgency),
            String(record.stoolEffort)
        ]
        .map(escapeCSV)
        .joined(separator: ",")
    }

    private static func mealRow(for record: MealCSVRecord) throws -> String {
        [
            formatDate(record.date),
            try encodeJSON(record.foods)
        ]
        .map(escapeCSV)
        .joined(separator: ",")
    }

    private static func encodeJSON<Value: Encodable>(_ value: Value) throws -> String {
        let data = try JSONEncoder().encode(value)
        return String(decoding: data, as: UTF8.self)
    }

    private static func formatDate(_ date: Date) -> String {
        let formatter = ISO8601DateFormatter()
        formatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        return formatter.string(from: date)
    }

    private static func parseDate(_ value: String) -> Date? {
        let fractionalFormatter = ISO8601DateFormatter()
        fractionalFormatter.formatOptions = [.withInternetDateTime, .withFractionalSeconds]
        if let date = fractionalFormatter.date(from: value) {
            return date
        }

        let standardFormatter = ISO8601DateFormatter()
        standardFormatter.formatOptions = [.withInternetDateTime]
        return standardFormatter.date(from: value)
    }

    private static func escapeCSV(_ value: String) -> String {
        guard value.contains(where: { $0 == "," || $0 == "\"" || $0 == "\r" || $0 == "\n" }) else {
            return value
        }
        return "\"\(value.replacingOccurrences(of: "\"", with: "\"\""))\""
    }

    private static func parseRows(_ csv: String) throws -> [[String]] {
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var inQuotes = false
        var afterClosingQuote = false
        var index = csv.startIndex

        while index < csv.endIndex {
            let character = csv[index]
            let next = csv.index(after: index)

            if inQuotes {
                if character == "\"" {
                    if next < csv.endIndex && csv[next] == "\"" {
                        field.append("\"")
                        index = next
                    } else {
                        inQuotes = false
                        afterClosingQuote = true
                    }
                } else {
                    field.append(character)
                }
            } else {
                switch character {
                case ",":
                    row.append(field)
                    field = ""
                    afterClosingQuote = false
                case "\r", "\n":
                    row.append(field)
                    rows.append(row)
                    row = []
                    field = ""
                    afterClosingQuote = false
                    if character == "\r", next < csv.endIndex, csv[next] == "\n" {
                        index = next
                    }
                case "\"":
                    if field.isEmpty && !afterClosingQuote {
                        inQuotes = true
                    } else {
                        throw HistoryCSVError.malformedCSV
                    }
                case " " where afterClosingQuote, "\t" where afterClosingQuote:
                    break
                default:
                    if afterClosingQuote {
                        throw HistoryCSVError.malformedCSV
                    }
                    field.append(character)
                }
            }

            index = csv.index(after: index)
        }

        guard !inQuotes else {
            throw HistoryCSVError.malformedCSV
        }

        if !field.isEmpty || !row.isEmpty || afterClosingQuote {
            row.append(field)
            rows.append(row)
        }
        return rows
    }
}

enum ImportedHistoryCSV {
    case episodes([EpisodeCSVRecord])
    case meals([MealCSVRecord])
}

struct EpisodeCSVRecord {
    let onset: Date
    let movement: Date
    let intensity: Int
    let stress: Int
    let bloating: Bool
    let stoolConsistency: Int
    let stoolUrgency: Int
    let stoolEffort: Int

    init(episode: Episode) {
        onset = episode.onset
        movement = episode.movement
        intensity = episode.intensity
        stress = episode.stress
        bloating = episode.bloating
        stoolConsistency = episode.stoolConsistency
        stoolUrgency = episode.stoolUrgency
        stoolEffort = episode.stoolEffort
    }

    init(
        onset: Date,
        movement: Date,
        intensity: Int,
        stress: Int,
        bloating: Bool,
        stoolConsistency: Int,
        stoolUrgency: Int,
        stoolEffort: Int
    ) {
        self.onset = onset
        self.movement = movement
        self.intensity = intensity
        self.stress = stress
        self.bloating = bloating
        self.stoolConsistency = stoolConsistency
        self.stoolUrgency = stoolUrgency
        self.stoolEffort = stoolEffort
    }

    func makeEpisode() -> Episode {
        Episode(
            onset: onset,
            movement: movement,
            intensity: intensity,
            stress: stress,
            bloating: bloating,
            stoolConsistency: stoolConsistency,
            stoolUrgency: stoolUrgency,
            stoolEffort: stoolEffort
        )
    }

    func isEquivalent(to other: EpisodeCSVRecord) -> Bool {
        abs(onset.timeIntervalSince(other.onset)) < 1
            && abs(movement.timeIntervalSince(other.movement)) < 1
            && intensity == other.intensity
            && stress == other.stress
            && bloating == other.bloating
            && stoolConsistency == other.stoolConsistency
            && stoolUrgency == other.stoolUrgency
            && stoolEffort == other.stoolEffort
    }
}

struct MealCSVRecord {
    let date: Date
    let foods: [Food]

    init(meal: Meal) {
        date = meal.date
        foods = meal.foods
    }

    init(date: Date, foods: [Food]) {
        self.date = date
        self.foods = foods
    }

    func makeMeal() -> Meal {
        Meal(date: date, foods: foods)
    }

    func isEquivalent(to other: MealCSVRecord) -> Bool {
        abs(date.timeIntervalSince(other.date)) < 1 && foods == other.foods
    }
}

private enum HistoryCSVError: LocalizedError {
    case invalidEncoding
    case invalidHeader
    case malformedCSV
    case invalidRow(row: Int)
    case invalidField(row: Int, name: String)
    case noRecords

    var errorDescription: String? {
        switch self {
        case .invalidEncoding:
            "The selected file is not valid UTF-8 text."
        case .invalidHeader:
            "This CSV is not a Digesti episode or meal export."
        case .malformedCSV:
            "The CSV contains malformed quoting."
        case .invalidRow(let row):
            "Row \(row) has an unexpected number of columns."
        case .invalidField(let row, let name):
            "Row \(row) contains an invalid \(name) value."
        case .noRecords:
            "The CSV contains no records."
        }
    }
}
