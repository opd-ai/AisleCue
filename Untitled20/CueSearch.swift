//
//  CueSearch.swift
//  Untitled20
//
//  Finding a word or phrase anywhere in a ceremony's cue book: the titles, the
//  spoken script, the name notes and the reminders.
//

import SwiftUI

// MARK: - Hit

/// One cue that holds the search term, with the lines it was found on so the
/// officiant sees the phrase in place rather than just its cue title.
struct CueSearchHit: Identifiable {
    /// Which part of the cue card the term was found in.
    enum Field {
        case script
        case nameNote
        case reminder

        /// The small label above a matching line.
        var label: String {
            switch self {
            case .script: return "Script"
            case .nameNote: return "Name note"
            case .reminder: return "Reminder"
            }
        }

        /// The same glyph the cue cards use for that part.
        var icon: String {
            switch self {
            case .script: return "text.alignleft"
            case .nameNote: return "text.bubble"
            case .reminder: return "bell"
            }
        }

        var tint: Color {
            switch self {
            case .script: return Theme.inkSoft
            case .nameNote: return Theme.gold
            case .reminder: return Theme.inkSoft
            }
        }
    }

    /// One matching line, ready to show with the term picked out.
    struct Line {
        let field: Field
        let text: String
    }

    let cueID: UUID
    /// The cue's place in the book, counting from one.
    let number: Int
    /// The cue's section title. It sits at the top of the row, so a match in it
    /// is picked out there rather than repeated below.
    let title: String
    let titleMatches: Bool
    /// The matching lines: the script, then the name note, then the reminder.
    let lines: [Line]

    var id: UUID { cueID }
}

// MARK: - Search

enum CueSearch {
    /// Case and accents are forgiven: "saoirse" finds "Saoirse", and "cafe"
    /// finds "café".
    private static let options: String.CompareOptions = [.caseInsensitive, .diacriticInsensitive]

    /// A script line longer than this is shown as a window around the match.
    private static let excerptLimit = 150
    /// How much of the line to keep before the match.
    private static let leadingContext = 30
    /// A script can match the phrase many times; a couple of lines say enough.
    private static let maximumScriptLines = 2

    /// Every cue holding the phrase, in book order.
    static func hits(in cues: [CueCard], query: String) -> [CueSearchHit] {
        let term = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return [] }

        var hits: [CueSearchHit] = []

        for (index, cue) in cues.enumerated() {
            var lines: [CueSearchHit.Line] = []

            for line in scriptLines(in: cue.script, term: term) {
                lines.append(CueSearchHit.Line(field: .script, text: line))
            }

            let nameNote = cue.nameNote.trimmingCharacters(in: .whitespacesAndNewlines)
            if holds(nameNote, term) {
                lines.append(.init(field: .nameNote, text: excerpt(nameNote, term: term)))
            }

            let reminder = cue.reminder.trimmingCharacters(in: .whitespacesAndNewlines)
            if holds(reminder, term) {
                lines.append(.init(field: .reminder, text: excerpt(reminder, term: term)))
            }

            let title = cue.title.trimmingCharacters(in: .whitespacesAndNewlines)
            let titleMatches = holds(title, term)
            guard titleMatches || !lines.isEmpty else { continue }

            hits.append(
                CueSearchHit(cueID: cue.id,
                             number: index + 1,
                             title: title,
                             titleMatches: titleMatches,
                             lines: lines)
            )
        }

        return hits
    }

    /// The public way to ask whether a line of a cue holds the term, for the
    /// views that pick the phrase out of a title.
    static func holds(_ text: String, _ term: String) -> Bool {
        let trimmed = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return false }
        return text.range(of: trimmed, options: options) != nil
    }

    // MARK: - Matching lines

    private static func scriptLines(in script: String, term: String) -> [String] {
        let matching = script
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .filter { holds($0, term) }

        return matching.prefix(maximumScriptLines).map { excerpt($0, term: term) }
    }

    /// A line of script shown whole when it is short enough to read, and as a
    /// window around the match when it is a long paragraph.
    private static func excerpt(_ text: String, term: String) -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.count > excerptLimit,
              let match = trimmed.range(of: term, options: options)
        else { return trimmed }

        let matchStart = trimmed.distance(from: trimmed.startIndex, to: match.lowerBound)
        let matchEnd = trimmed.distance(from: trimmed.startIndex, to: match.upperBound)

        var lower = max(0, matchStart - leadingContext)
        if lower > 0 {
            let start = trimmed.index(trimmed.startIndex, offsetBy: lower)
            if let space = trimmed[start...].firstIndex(where: { $0.isWhitespace }) {
                let candidate = trimmed.distance(from: trimmed.startIndex, to: space) + 1
                if candidate <= matchStart { lower = candidate }
            }
        }

        var upper = min(trimmed.count, lower + excerptLimit)
        if upper < trimmed.count {
            let end = trimmed.index(trimmed.startIndex, offsetBy: upper)
            if let space = trimmed[..<end].lastIndex(where: { $0.isWhitespace }) {
                let candidate = trimmed.distance(from: trimmed.startIndex, to: space)
                if candidate >= matchEnd { upper = candidate }
            }
        }

        let start = trimmed.index(trimmed.startIndex, offsetBy: lower)
        let end = trimmed.index(trimmed.startIndex, offsetBy: upper)

        var window = String(trimmed[start..<end])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if lower > 0 { window = "…" + window }
        if upper < trimmed.count { window += "…" }
        return window
    }

    // MARK: - Highlighting

    /// The text with every appearance of the term picked out in gold, so the
    /// matching line reads in place.
    static func highlighted(_ text: String, term: String) -> AttributedString {
        let searchTerm = term.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !searchTerm.isEmpty else { return AttributedString(text) }

        var result = AttributedString()
        var cursor = text.startIndex

        while cursor < text.endIndex,
              let match = text.range(of: searchTerm, options: options, range: cursor..<text.endIndex),
              !match.isEmpty {
            if cursor < match.lowerBound {
                result.append(AttributedString(String(text[cursor..<match.lowerBound])))
            }

            var piece = AttributedString(String(text[match]))
            piece.foregroundColor = Theme.ink
            piece.backgroundColor = Theme.gold.opacity(0.22)
            piece.inlinePresentationIntent = .stronglyEmphasized
            result.append(piece)

            cursor = match.upperBound
        }

        if cursor < text.endIndex {
            result.append(AttributedString(String(text[cursor...])))
        }

        return result
    }
}
