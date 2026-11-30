//
//  DayPlanTextBuilder.swift
//  Untitled20
//
//  Builds a plain-text, on-device day plan for sharing with the planner.
//

import Foundation

struct DayPlanShare: Identifiable {
    let id = UUID()
    let text: String
}

enum DayPlanTextBuilder {
    static func makePlan(for ceremony: Ceremony) -> String {
        let date = ceremony.date.formatted(
            .dateTime.weekday(.wide).month(.wide).day().year()
        )
        let plannerDetails = [ceremony.trimmedPlannerName, ceremony.trimmedPlannerPhone]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")

        var lines = [
            "Here's the plan for \(ceremony.displayTitle)'s ceremony.",
            "",
            "CEREMONY DETAILS",
            "Couple: \(ceremony.displayTitle)",
            "Date: \(date)",
            "Start time: \(ceremony.timeText)",
            "Venue: \(valueOrNotSet(ceremony.venue))",
            "Full address: \(valueOrNotSet(ceremony.trimmedVenueAddress))",
            "Arrival time: \(ceremony.arrivalTime.map(CueSchedule.clockLabel(for:)) ?? "Not set")",
            "Planner contact: \(plannerDetails.isEmpty ? "Not set" : plannerDetails)",
            "",
            "RUNNING ORDER"
        ]

        let plan = CueSchedule.plan(for: ceremony)
        if plan.isEmpty {
            lines.append("No cues added yet.")
        } else {
            lines.append(contentsOf: plan.map { plannedCue in
                let cue = ceremony.cues[plannedCue.index]
                let title = cue.title.trimmingCharacters(in: .whitespacesAndNewlines)
                return "\(plannedCue.startText) — \(title.isEmpty ? "Untitled cue" : title)"
            })
        }

        return lines.joined(separator: "\n")
    }

    private static func valueOrNotSet(_ value: String) -> String {
        value.isEmpty ? "Not set" : value
    }
}
