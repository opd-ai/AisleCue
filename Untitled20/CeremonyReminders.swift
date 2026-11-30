//
//  CeremonyReminders.swift
//  Untitled20
//
//  Local notifications for the moments an officiant wants a nudge before the
//  ceremony: the evening before, shortly before the start, and at arrival.
//

import Foundation
import UserNotifications

// MARK: - Reminders

enum CeremonyReminders {

    /// Choices offered for how long before the ceremony the second reminder arrives.
    static let leadTimeOptions = [15, 30, 60, 120]

    static func leadTimeOptionText(minutes: Int) -> String {
        switch minutes {
        case 60: return "1 hour"
        case 120: return "2 hours"
        default: return "\(minutes) minutes"
        }
    }

    static func leadTimeText(minutes: Int) -> String {
        switch minutes {
        case 60: return "an hour"
        case 120: return "2 hours"
        default: return "\(minutes) minutes"
        }
    }

    /// One notification a ceremony can have booked.
    struct Reminder: Identifiable, Equatable, Sendable {
        enum Kind: String, Sendable {
            case eveningBefore
            case hourBefore
            case arrivalTime
        }

        let kind: Kind
        let fireDate: Date
        let title: String
        let body: String
        let leadMinutes: Int?

        var id: String { kind.rawValue }

        /// The heading over this reminder's time on the ceremony screen.
        var label: String {
            switch kind {
            case .eveningBefore: return "Evening before"
            case .hourBefore:
                return "\(CeremonyReminders.leadTimeText(minutes: leadMinutes ?? 60)) before"
            case .arrivalTime: return "At arrival time"
            }
        }

        var systemImage: String {
            switch kind {
            case .eveningBefore: return "moon.stars"
            case .hourBefore: return "bell"
            case .arrivalTime: return "figure.walk"
            }
        }

        /// The moment it will arrive, such as "Fri 12 Sep, 7:00 PM".
        var fireText: String {
            fireDate.formatted(
                .dateTime
                    .weekday(.abbreviated)
                    .month(.abbreviated)
                    .day()
                    .hour()
                    .minute()
            )
        }
    }

    // MARK: - The three moments

    /// The reminders a ceremony still has ahead of it. A moment that has
    /// already gone by is left out, so nothing is ever booked into the past.
    static func reminders(for ceremony: Ceremony,
                          now: Date = Date(),
                          includeStandard: Bool? = nil,
                          includeArrival: Bool? = nil) -> [Reminder] {
        let calendar = Calendar.current
        let couple = ceremony.displayTitle
        let venue = ceremony.venue.trimmingCharacters(in: .whitespacesAndNewlines)
        let wantsStandard = includeStandard ?? ceremony.remindersEnabled
        let wantsArrival = includeArrival ?? ceremony.arrivalReminderEnabled

        var reminders: [Reminder] = []

        if wantsStandard {
            // The evening before: check the kit.
            let ceremonyDay = calendar.startOfDay(for: ceremony.date)
            if let dayBefore = calendar.date(byAdding: .day, value: -1, to: ceremonyDay),
               let evening = calendar.date(bySettingHour: ceremony.eveningReminderHour,
                                           minute: 0,
                                           second: 0,
                                           of: dayBefore),
               evening > now {
                reminders.append(
                    Reminder(
                        kind: .eveningBefore,
                        fireDate: evening,
                        title: "Ceremony tomorrow",
                        body: "Check the day-of kit for \(couple): licence, rings, vow cards and mic batteries.",
                        leadMinutes: nil
                    )
                )
            }

            // Before the start: the couple, the venue, the start.
            let leadMinutes = ceremony.startReminderLeadMinutes
            let beforeStart = ceremony.scheduledStart.addingTimeInterval(-TimeInterval(leadMinutes * 60))
            if beforeStart > now {
                reminders.append(
                    Reminder(
                        kind: .hourBefore,
                        fireDate: beforeStart,
                        title: "\(couple) in \(leadTimeText(minutes: leadMinutes))",
                        body: venue.isEmpty
                            ? "\(couple) starts at \(ceremony.timeText)."
                            : "\(couple) at \(venue) starts at \(ceremony.timeText).",
                        leadMinutes: leadMinutes
                    )
                )
            }
        }

        if wantsArrival,
           let arrivalDate = arrivalDate(for: ceremony),
           arrivalDate > now {
            let arrivalText = arrivalDate.formatted(.dateTime.hour().minute())
            reminders.append(
                Reminder(
                    kind: .arrivalTime,
                    fireDate: arrivalDate,
                    title: "Time to arrive for \(couple)",
                    body: venue.isEmpty
                        ? "Your arrival time is \(arrivalText)."
                        : "Arrive at \(venue) by \(arrivalText).",
                    leadMinutes: nil
                )
            )
        }

        return reminders
    }

    /// Combines the saved arrival clock time with the ceremony's current date.
    private static func arrivalDate(for ceremony: Ceremony) -> Date? {
        guard let arrivalTime = ceremony.arrivalTime else { return nil }
        let calendar = Calendar.current
        var components = calendar.dateComponents([.year, .month, .day], from: ceremony.date)
        let time = calendar.dateComponents([.hour, .minute], from: arrivalTime)
        components.hour = time.hour
        components.minute = time.minute
        return calendar.date(from: components)
    }

    // MARK: - Identifiers

    static func identifier(for ceremonyID: UUID, kind: Reminder.Kind) -> String {
        "ceremony-\(ceremonyID.uuidString)-\(kind.rawValue)"
    }

    static func identifiers(for ceremonyID: UUID) -> [String] {
        [Reminder.Kind.eveningBefore, .hourBefore, .arrivalTime].map {
            identifier(for: ceremonyID, kind: $0)
        }
    }

    // MARK: - Permission

    /// Asks for notification permission the first time; afterwards it simply
    /// reports whether it has been granted.
    static func requestAuthorization() async -> Bool {
        let center = UNUserNotificationCenter.current()
        let settings = await center.notificationSettings()

        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        case .denied:
            return false
        case .notDetermined:
            return (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        @unknown default:
            return false
        }
    }

    /// Whether the app may post notifications at all, asked without prompting.
    static func isAuthorized() async -> Bool {
        let settings = await UNUserNotificationCenter.current().notificationSettings()
        switch settings.authorizationStatus {
        case .authorized, .provisional, .ephemeral:
            return true
        default:
            return false
        }
    }

    // MARK: - Scheduling

    /// Books the ceremony's enabled reminders, replacing any it already had.
    /// The arrival reminder is independent of the two standard reminders.
    @discardableResult
    static func schedule(for ceremony: Ceremony) async -> [Reminder] {
        let center = UNUserNotificationCenter.current()
        let wanted = reminders(for: ceremony)

        center.removePendingNotificationRequests(withIdentifiers: identifiers(for: ceremony.id))

        for reminder in wanted {
            let content = UNMutableNotificationContent()
            content.title = reminder.title
            content.body = reminder.body
            content.sound = .default
            content.threadIdentifier = "ceremony-\(ceremony.id.uuidString)"

            let components = Calendar.current.dateComponents(
                [.year, .month, .day, .hour, .minute],
                from: reminder.fireDate
            )
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)

            let request = UNNotificationRequest(
                identifier: identifier(for: ceremony.id, kind: reminder.kind),
                content: content,
                trigger: trigger
            )
            try? await center.add(request)
        }

        return wanted
    }

    /// Takes the ceremony's reminders back off the device.
    static func cancel(for ceremonyID: UUID) {
        UNUserNotificationCenter.current()
            .removePendingNotificationRequests(withIdentifiers: identifiers(for: ceremonyID))
    }
}
