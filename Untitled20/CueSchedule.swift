//
//  CueSchedule.swift
//  Untitled20
//
//  The running order in clock times: when each cue should start, worked out
//  from the ceremony's start time and how long each cue is expected to take.
//

import Foundation

// MARK: - Planned cue

/// Where a cue's planned length came from, so it is clear what is driving the
/// running order.
enum PlannedCueSource {
    /// Measured while rehearsing the book.
    case rehearsal
    /// The officiant's own estimate for this cue.
    case estimate
    /// Guessed from how much there is to read.
    case suggested
}

/// When one cue should start, and how long it is expected to run.
struct PlannedCue: Identifiable, Equatable {
    let cueID: UUID
    let index: Int
    let start: Date
    let duration: TimeInterval
    let source: PlannedCueSource

    var id: UUID { cueID }

    var end: Date { start.addingTimeInterval(duration) }

    var startText: String { CueSchedule.clockLabel(for: start) }
}

// MARK: - Schedule

enum CueSchedule {
    /// Roughly how many words the officiant gets through in a minute; only used
    /// to suggest a length for a cue that has never been timed.
    private static let readingPace: Double = 130
    /// A cue with nothing to read still takes a moment of the ceremony, like the
    /// ring exchange or waiting for a reader to reach the mic.
    private static let silentCueLength: TimeInterval = 60
    private static let shortestCue: TimeInterval = 20

    /// The running order for a ceremony, counting from its scheduled start.
    static func plan(for ceremony: Ceremony) -> [PlannedCue] {
        plan(cues: ceremony.cues, start: ceremony.scheduledStart, rehearsal: ceremony.rehearsal)
    }

    /// Walks the book cue by cue, stacking each length onto the one before it.
    static func plan(cues: [CueCard],
                     start: Date,
                     rehearsal: RehearsalResult? = nil) -> [PlannedCue] {
        var cursor = start
        var planned: [PlannedCue] = []
        planned.reserveCapacity(cues.count)

        for (index, cue) in cues.enumerated() {
            let length = length(for: cue, rehearsal: rehearsal)
            planned.append(
                PlannedCue(cueID: cue.id,
                           index: index,
                           start: cursor,
                           duration: length.duration,
                           source: length.source)
            )
            cursor = cursor.addingTimeInterval(length.duration)
        }

        return planned
    }

    /// Rehearsed timings count first — they are what the ceremony actually took.
    /// Without one, the officiant's estimate for the cue is used, and failing
    /// that a length suggested by the script.
    static func length(for cue: CueCard,
                       rehearsal: RehearsalResult?) -> (duration: TimeInterval, source: PlannedCueSource) {
        if let timed = rehearsal?.duration(for: cue.id), timed > 0 {
            return (timed, .rehearsal)
        }
        if let estimate = cue.estimatedDuration, estimate > 0 {
            return (estimate, .estimate)
        }
        return (suggestedLength(for: cue), .suggested)
    }

    /// A length to start from, guessed from how much there is to read. The
    /// officiant can replace it with their own estimate on the cue.
    static func suggestedLength(for cue: CueCard) -> TimeInterval {
        let words = cue.script.split(whereSeparator: { $0.isWhitespace }).count
        guard words > 0 else { return silentCueLength }
        let seconds = Double(words) / readingPace * 60
        return max(shortestCue, seconds.rounded())
    }

    // MARK: - Reading the plan

    /// A clock time such as 4:05 PM, in the device's own format.
    static func clockLabel(for date: Date) -> String {
        date.formatted(.dateTime.hour().minute())
    }

    /// How far past the cue's planned start it is now: positive when running
    /// late, negative when ahead of the plan.
    static func drift(for planned: PlannedCue, now: Date = Date()) -> TimeInterval {
        now.timeIntervalSince(planned.start)
    }

    static func driftLabel(for drift: TimeInterval) -> String {
        let minutes = Int((abs(drift) / 60).rounded())
        guard minutes >= 1 else { return "On time" }
        return drift > 0 ? "\(minutes) min behind" : "\(minutes) min ahead"
    }
}
