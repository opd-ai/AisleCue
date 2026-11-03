//
//  Models.swift
//  Untitled20
//

import Foundation
import SwiftUI

// MARK: - Cue card

struct CueCard: Identifiable, Codable, Equatable, Hashable {
    var id = UUID()
    var title: String
    var script: String
    var nameNote: String = ""
    var reminder: String = ""
}

// MARK: - Ceremony

struct Ceremony: Identifiable, Codable, Equatable {
    var id = UUID()
    var coupleNames: String
    var venue: String
    var date: Date
    var startTime: Date
    var cues: [CueCard]

    init(id: UUID = UUID(),
         coupleNames: String = "",
         venue: String = "",
         date: Date = Date(),
         startTime: Date = Ceremony.defaultStartTime,
         cues: [CueCard] = []) {
        self.id = id
        self.coupleNames = coupleNames
        self.venue = venue
        self.date = date
        self.startTime = startTime
        self.cues = cues
    }

    static var defaultStartTime: Date {
        Calendar.current.date(bySettingHour: 16, minute: 0, second: 0, of: Date()) ?? Date()
    }

    var scheduledStart: Date {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.year, .month, .day], from: date)
        let timeComponents = calendar.dateComponents([.hour, .minute], from: startTime)
        components.hour = timeComponents.hour
        components.minute = timeComponents.minute
        return calendar.date(from: components) ?? date
    }

    var isUpcoming: Bool {
        scheduledStart >= Calendar.current.startOfDay(for: Date())
    }

    var displayTitle: String {
        coupleNames.isEmpty ? "Untitled ceremony" : coupleNames
    }

    var dateText: String {
        date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }

    var timeText: String {
        startTime.formatted(.dateTime.hour().minute())
    }

    var metadataLine: String {
        [dateText, venue.trimmingCharacters(in: .whitespaces), timeText]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    var cueCountText: String {
        if cues.isEmpty { return "Draft" }
        return cues.count == 1 ? "1 cue" : "\(cues.count) cues"
    }
}

// MARK: - Store (on-device persistence)

final class CeremonyStore: ObservableObject {
    @Published var ceremonies: [Ceremony] = []

    private let fileURL: URL

    init() {
        let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = directory.appendingPathComponent("ceremonies.json")
        load()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([Ceremony].self, from: data)
        else { return }
        ceremonies = decoded
    }

    func save() {
        guard let data = try? JSONEncoder().encode(ceremonies) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    func add(_ ceremony: Ceremony) {
        ceremonies.append(ceremony)
        save()
    }

    func upsert(_ ceremony: Ceremony) {
        if let index = ceremonies.firstIndex(where: { $0.id == ceremony.id }) {
            ceremonies[index] = ceremony
        } else {
            ceremonies.append(ceremony)
        }
        save()
    }

    func mutate(_ id: UUID, _ change: (inout Ceremony) -> Void) {
        guard let index = ceremonies.firstIndex(where: { $0.id == id }) else { return }
        change(&ceremonies[index])
        save()
    }

    func delete(_ ceremony: Ceremony) {
        ceremonies.removeAll { $0.id == ceremony.id }
        save()
    }

    func sortedForDisplay() -> [Ceremony] {
        ceremonies.sorted { a, b in
            if a.isUpcoming != b.isUpcoming { return a.isUpcoming }
            return a.scheduledStart < b.scheduledStart
        }
    }

    func binding(for id: UUID) -> Binding<Ceremony> {
        Binding(
            get: { self.ceremonies.first(where: { $0.id == id }) ?? Ceremony() },
            set: { self.upsert($0) }
        )
    }

    func cueBinding(ceremonyID: UUID, cueID: UUID) -> Binding<CueCard> {
        Binding(
            get: {
                self.ceremonies.first(where: { $0.id == ceremonyID })?
                    .cues.first(where: { $0.id == cueID })
                ?? CueCard(title: "", script: "")
            },
            set: { newCue in
                self.mutate(ceremonyID) { ceremony in
                    if let index = ceremony.cues.firstIndex(where: { $0.id == cueID }) {
                        ceremony.cues[index] = newCue
                    }
                }
            }
        )
    }
}

// MARK: - Script parsing

enum ScriptParser {
    private static let sectionKeywords: [(keyword: String, title: String)] = [
        ("processional", "Processional"),
        ("welcome", "Welcome"),
        ("gathering", "Gathering"),
        ("declaration of intent", "Declaration of Intent"),
        ("reading", "Reading"),
        ("charge to the couple", "Charge to the Couple"),
        ("charge", "Charge to the Couple"),
        ("vows", "Vows"),
        ("exchange of vows", "Vows"),
        ("ring exchange", "Ring Exchange"),
        ("exchange of rings", "Ring Exchange"),
        ("unity", "Unity Ritual"),
        ("sand ceremony", "Sand Ceremony"),
        ("candle", "Unity Candle"),
        ("pronouncement", "Pronouncement"),
        ("first kiss", "The Kiss"),
        ("the kiss", "The Kiss"),
        ("blessing", "Blessing"),
        ("prayer", "Prayer"),
        ("closing", "Closing"),
        ("recessional", "Recessional")
    ]

    static func parse(_ raw: String) -> [CueCard] {
        let text = raw
            .replacingOccurrences(of: "\r\n", with: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return [] }

        var paragraphs = text
            .components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if paragraphs.count <= 1 {
            paragraphs = text
                .components(separatedBy: "\n")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
        }

        var cards: [CueCard] = []
        var pendingTitle: String?

        for paragraph in paragraphs {
            let lines = paragraph
                .components(separatedBy: "\n")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
            guard let first = lines.first else { continue }

            let shortTitle = isLikelyTitle(first)

            // A lone short line acts as a heading for the next block.
            if lines.count == 1 && shortTitle {
                pendingTitle = titleCase(first)
                continue
            }

            var title: String
            var script = paragraph

            if lines.count >= 2 && shortTitle {
                title = titleCase(first)
                script = lines.dropFirst().joined(separator: "\n")
            } else {
                title = pendingTitle
                    ?? keywordTitle(for: paragraph)
                    ?? "Cue \(cards.count + 1)"
            }
            pendingTitle = nil
            cards.append(CueCard(title: title, script: script))
        }

        return cards
    }

    static func splitProposal(_ script: String) -> (top: String, bottom: String) {
        let trimmed = script.trimmingCharacters(in: .whitespacesAndNewlines)
        if let range = trimmed.range(of: "\n\n") {
            return (
                String(trimmed[..<range.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines),
                String(trimmed[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }
        guard trimmed.count > 30 else { return (trimmed, "") }
        let middle = trimmed.index(trimmed.startIndex, offsetBy: trimmed.count / 2)
        var split = middle
        while split < trimmed.endIndex, !trimmed[split].isWhitespace {
            split = trimmed.index(after: split)
        }
        if split >= trimmed.endIndex {
            split = middle
            while split > trimmed.startIndex, !trimmed[trimmed.index(before: split)].isWhitespace {
                split = trimmed.index(before: split)
            }
        }
        return (
            String(trimmed[..<split]).trimmingCharacters(in: .whitespacesAndNewlines),
            String(trimmed[split...]).trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    private static func isLikelyTitle(_ line: String) -> Bool {
        let words = line.split(separator: " ")
        guard words.count <= 8 else { return false }
        let terminal = CharacterSet(charactersIn: ".!?:;,")
        guard line.rangeOfCharacter(from: terminal) == nil else { return false }
        return true
    }

    private static func keywordTitle(for paragraph: String) -> String? {
        for entry in sectionKeywords {
            if paragraph.range(of: "\\b\(entry.keyword)",
                               options: [.caseInsensitive, .regularExpression,
                                         .diacriticInsensitive]) != nil {
                return entry.title
            }
        }
        return nil
    }

    private static func titleCase(_ line: String) -> String {
        guard let first = line.first else { return line }
        return first.uppercased() + line.dropFirst()
    }
}