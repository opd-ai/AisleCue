//
//  RemindMeCard.swift
//  Untitled20
//
//  The reminder controls on the ceremony screen, and the moments booked for
//  the officiant: the evening before, before the start, and at arrival.
//

import SwiftUI
import UIKit

struct RemindMeCard: View {
    let ceremony: Ceremony
    var onSettingsChange: (Int, Int) -> Void
    /// Called with the state the standard reminders ended up in.
    var onChange: (Bool) -> Void
    /// Called with the independent arrival reminder state after it is booked or cancelled.
    var onArrivalReminderChange: (Bool) -> Void

    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase

    /// Set when the app may not post notifications, so the switch can point at
    /// Settings instead of silently refusing.
    @State private var permissionDenied = false
    /// True while permission is being asked for or reminders are updated.
    @State private var isBusy = false

    private var scheduled: [CeremonyReminders.Reminder] {
        CeremonyReminders.reminders(for: ceremony)
    }

    private var scheduledStandard: [CeremonyReminders.Reminder] {
        CeremonyReminders.reminders(for: ceremony, includeStandard: true, includeArrival: false)
    }

    private var scheduledArrival: [CeremonyReminders.Reminder] {
        CeremonyReminders.reminders(for: ceremony, includeStandard: false, includeArrival: true)
    }

    /// A ceremony whose standard reminder moments have passed has nothing left
    /// for the main switch to schedule.
    private var canSchedule: Bool {
        !scheduledStandard.isEmpty
    }

    private var remindersOn: Binding<Bool> {
        Binding(
            get: { ceremony.remindersEnabled && canSchedule && !permissionDenied },
            set: { newValue in
                Task { await setEnabled(newValue) }
            }
        )
    }

    private var arrivalReminderOn: Binding<Bool> {
        Binding(
            get: { ceremony.arrivalReminderEnabled },
            set: { newValue in
                Task { await setArrivalReminderEnabled(newValue) }
            }
        )
    }

    private var eveningHourBinding: Binding<Int> {
        Binding(
            get: { ceremony.eveningReminderHour },
            set: { onSettingsChange($0, ceremony.startReminderLeadMinutes) }
        )
    }

    private var leadMinutesBinding: Binding<Int> {
        Binding(
            get: { ceremony.startReminderLeadMinutes },
            set: { onSettingsChange(ceremony.eveningReminderHour, $0) }
        )
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            header
            detail
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
        .task(id: ceremony.id) {
            await refreshPermission()
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await refreshPermission() }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(spacing: 10) {
            Label("Remind me", systemImage: "bell.badge")
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.gold)

            Spacer(minLength: 8)

            Toggle("", isOn: remindersOn)
                .labelsHidden()
                .tint(Theme.gold)
                .disabled(!canSchedule || isBusy)
                .accessibilityLabel("Remind me before the ceremony")
                .accessibilityHint("Schedules the evening-before and before-start notifications")
        }
    }

    // MARK: - Reminder settings and times

    private var detail: some View {
        Group {
            if permissionDenied {
                deniedNote
            } else {
                VStack(alignment: .leading, spacing: 12) {
                    if canSchedule {
                        reminderSettings
                        if ceremony.remindersEnabled {
                            reminderRows(scheduledStandard)
                        } else {
                            quietLine
                        }
                    } else {
                        quietLine
                    }

                    arrivalReminderControl
                    if ceremony.arrivalReminderEnabled {
                        if let reminder = scheduledArrival.first {
                            reminderRow(reminder)
                        } else {
                            Text("No upcoming arrival reminder.")
                                .font(.footnote)
                                .foregroundStyle(Theme.inkSoft)
                        }
                    }
                }
            }
        }
    }

    private var reminderSettings: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(spacing: 8) {
                Image(systemName: "moon.stars")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.gold)
                    .frame(width: 18)
                Text("Evening before")
                    .font(.subheadline)
                    .foregroundStyle(Theme.inkSoft)
                Spacer(minLength: 4)
                Picker("Evening reminder time", selection: eveningHourBinding) {
                    ForEach(0..<24, id: \.self) { hour in
                        Text(eveningTimeText(hour)).tag(hour)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .tint(Theme.gold)
                .disabled(isBusy)
                .accessibilityLabel("Evening-before reminder time")
            }

            HStack(spacing: 8) {
                Image(systemName: "bell")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.gold)
                    .frame(width: 18)
                Text("Before the start")
                    .font(.subheadline)
                    .foregroundStyle(Theme.inkSoft)
                Spacer(minLength: 4)
                Picker("Second reminder lead time", selection: leadMinutesBinding) {
                    ForEach(CeremonyReminders.leadTimeOptions, id: \.self) { minutes in
                        Text(CeremonyReminders.leadTimeOptionText(minutes: minutes))
                            .tag(minutes)
                    }
                }
                .labelsHidden()
                .pickerStyle(.menu)
                .tint(Theme.gold)
                .disabled(isBusy)
                .accessibilityLabel("Second reminder lead time")
            }
        }
    }

    private var arrivalReminderControl: some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 8) {
                Image(systemName: "figure.walk")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.gold)
                    .frame(width: 18)

                Text("At arrival time")
                    .font(.subheadline)
                    .foregroundStyle(Theme.inkSoft)

                Spacer(minLength: 8)

                Toggle("", isOn: arrivalReminderOn)
                    .labelsHidden()
                    .tint(Theme.gold)
                    .disabled(ceremony.arrivalTime == nil || isBusy)
                    .accessibilityLabel("Arrival-time reminder")
                    .accessibilityHint(ceremony.arrivalTime == nil
                                       ? "Set an arrival time in ceremony details to enable this reminder"
                                       : "Schedules a notification at the saved arrival time")
            }

            if ceremony.arrivalTime == nil {
                Text("Set an arrival time in Edit details to enable this reminder.")
                    .font(.footnote)
                    .foregroundStyle(Theme.inkSoft.opacity(0.85))
                    .padding(.leading, 26)
            }
        }
    }

    private func eveningTimeText(_ hour: Int) -> String {
        let date = Calendar.current.date(bySettingHour: hour, minute: 0, second: 0, of: Date()) ?? Date()
        return date.formatted(.dateTime.hour().minute())
    }

    private func reminderRows(_ reminders: [CeremonyReminders.Reminder]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            ForEach(reminders) { reminder in
                reminderRow(reminder)
            }
        }
    }

    private func reminderRow(_ reminder: CeremonyReminders.Reminder) -> some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: reminder.systemImage)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.gold)
                .frame(width: 18)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 3) {
                Text(reminder.label)
                    .font(.caption)
                    .foregroundStyle(Theme.inkSoft)

                Text(reminder.fireText)
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.ink)
            }

            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(reminder.label), \(reminder.fireText)")
        .accessibilityValue("Scheduled")
    }

    private var quietLine: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("No reminders scheduled.")
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)

            Text("Turn this on for a nudge at the times above.")
                .font(.footnote)
                .foregroundStyle(Theme.inkSoft.opacity(0.85))
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - Permission refused

    private var deniedNote: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Notifications are off for AisleCue, so no reminders can be set.")
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                if let url = URL(string: UIApplication.openSettingsURLString) {
                    openURL(url)
                }
            } label: {
                Label("Open Settings", systemImage: "gearshape")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.gold)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 7)
                    .background(Theme.goldSoft, in: Capsule())
            }
            .buttonStyle(.plain)
        }
    }

    // MARK: - Actions

    @MainActor
    private func setEnabled(_ enabled: Bool) async {
        guard !isBusy else { return }
        isBusy = true
        defer { isBusy = false }

        var updated = ceremony
        updated.remindersEnabled = enabled

        if enabled {
            let granted = await CeremonyReminders.requestAuthorization()
            guard granted else {
                permissionDenied = true
                return
            }
            permissionDenied = false
        }

        let booked = await CeremonyReminders.schedule(for: updated)
        let standardBooked = booked.contains { $0.kind != .arrivalTime }
        onChange(enabled && standardBooked)
    }

    @MainActor
    private func setArrivalReminderEnabled(_ enabled: Bool) async {
        guard !isBusy, ceremony.arrivalTime != nil else { return }
        isBusy = true
        defer { isBusy = false }

        var updated = ceremony
        updated.arrivalReminderEnabled = enabled

        if enabled {
            let granted = await CeremonyReminders.requestAuthorization()
            guard granted else {
                permissionDenied = true
                return
            }
            permissionDenied = false
        }

        _ = await CeremonyReminders.schedule(for: updated)
        onArrivalReminderChange(enabled)
    }

    /// A reminder the officiant set may have lapsed because notifications were
    /// turned off in Settings meanwhile.
    @MainActor
    private func refreshPermission() async {
        let authorized = await CeremonyReminders.isAuthorized()
        permissionDenied = !scheduled.isEmpty && !authorized
    }
}
