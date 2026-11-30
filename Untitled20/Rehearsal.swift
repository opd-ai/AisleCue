//
//  Rehearsal.swift
//  Untitled20
//

import Foundation

// MARK: - Stored timings

/// Timings captured while walking a cue book in rehearsal mode.
struct RehearsalResult: Codable, Equatable {
    /// Seconds spent on each cue, keyed by the cue's id.
    var cueDurations: [UUID: TimeInterval] = [:]
    /// Whole ceremony, from the first cue to the moment rehearsal finished.
    var totalDuration: TimeInterval = 0
    var recordedAt: Date = Date()

    func duration(for cueID: UUID) -> TimeInterval? {
        cueDurations[cueID]
    }

    var recordedText: String {
        recordedAt.formatted(.dateTime.month(.abbreviated).day().hour().minute())
    }

    /// Full length for the booked-slot comparison the officiant makes.
    var totalText: String {
        DurationFormat.clock(totalDuration)
    }
}

// MARK: - Formatting

enum DurationFormat {
    /// Minutes and seconds, with hours only when they are needed.
    static func clock(_ seconds: TimeInterval) -> String {
        let total = Int(max(0, seconds).rounded())
        let hours = total / 3600
        let minutes = (total % 3600) / 60
        let secs = total % 60
        if hours > 0 {
            return String(format: "%d:%02d:%02d", hours, minutes, secs)
        }
        return String(format: "%d:%02d", minutes, secs)
    }
}

// MARK: - Live rehearsal timer

/// Tracks how long the presenter has spent on each cue while moving back and
/// forth through the book. Going back to a cue keeps the time already banked
/// for it and keeps counting from there.
struct RehearsalSession {
    let startedAt: Date
    private var cueStartedAt: Date
    private var currentCueID: UUID?
    private var accumulated: [CueID: TimeInterval] = [:]

    typealias CueID = UUID

    init(startedAt: Date = Date()) {
        self.startedAt = startedAt
        self.cueStartedAt = startedAt
    }

    /// Begins timing a cue. Time already banked for that cue is kept.
    mutating func begin(cueID: UUID?, at date: Date = Date()) {
        currentCueID = cueID
        cueStartedAt = date
    }

    /// Banks the time spent on the cue currently being stepped through.
    mutating func endCue(at date: Date = Date()) {
        guard let cueID = currentCueID else {
            cueStartedAt = date
            return
        }
        let segment = max(0, date.timeIntervalSince(cueStartedAt))
        accumulated[cueID, default: 0] += segment
        cueStartedAt = date
    }

    func elapsed(for cueID: UUID, at date: Date = Date()) -> TimeInterval {
        let banked = accumulated[cueID] ?? 0
        guard cueID == currentCueID else { return banked }
        return banked + max(0, date.timeIntervalSince(cueStartedAt))
    }

    func elapsedTotal(at date: Date = Date()) -> TimeInterval {
        max(0, date.timeIntervalSince(startedAt))
    }

    func result(for cueIDs: [UUID], at date: Date = Date()) -> RehearsalResult {
        var durations: [UUID: TimeInterval] = [:]
        for id in cueIDs {
            let value = elapsed(for: id, at: date)
            if value > 0 {
                durations[id] = value
            }
        }
        return RehearsalResult(
            cueDurations: durations,
            totalDuration: elapsedTotal(at: date),
            recordedAt: date
        )
    }
}
