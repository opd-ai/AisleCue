//
//  DuplicateCeremonyView.swift
//  Untitled20
//
//  Copies a cue book the officiant has already shaped into a new ceremony:
//  the same cues, script, name notes and reminders, with the couple and date
//  of the new ceremony asked for before it joins the home list.
//

import SwiftUI

struct DuplicateCeremonySheet: View {
    let ceremony: Ceremony
    let onCopy: (Ceremony) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var coupleNames = ""
    @State private var venue = ""
    @State private var date: Date
    @State private var startTime: Date

    init(ceremony: Ceremony, onCopy: @escaping (Ceremony) -> Void) {
        self.ceremony = ceremony
        self.onCopy = onCopy
        _date = State(initialValue: ceremony.date)
        _startTime = State(initialValue: ceremony.startTime)
    }

    private var trimmedNames: String {
        coupleNames.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Couple") {
                    TextField("e.g. Chloe & Marcus", text: $coupleNames)
                        .font(Theme.serif(.body))
                }
                Section("Where & when") {
                    TextField("Venue", text: $venue)
                    DatePicker("Date", selection: $date, displayedComponents: .date)
                    DatePicker("Start time", selection: $startTime, displayedComponents: .hourAndMinute)
                }
                Section {
                    copiedCues
                } header: {
                    Text("Copied cue book · \(ceremony.cues.count)")
                } footer: {
                    Text("The same cues come across in order, with the script, name notes and reminders you've already written. Both notes — what the couple asked for and what you kept after the ceremony — come too. People, checklist ticks and rehearsal timings start again for this couple.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ivory)
            .navigationTitle("Duplicate ceremony")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create copy") {
                        onCopy(copyOfBook)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(trimmedNames.isEmpty)
                }
            }
        }
        .tint(Theme.gold)
    }

    /// The new ceremony this sheet will save, once the details are filled in.
    private var copyOfBook: Ceremony {
        ceremony.copyOfCueBook(
            coupleNames: trimmedNames,
            venue: venue.trimmingCharacters(in: .whitespacesAndNewlines),
            date: date,
            startTime: startTime
        )
    }

    @ViewBuilder
    private var copiedCues: some View {
        if ceremony.cues.isEmpty {
            Text("This cue book is still empty, so the copy starts empty too.")
                .font(.footnote)
                .foregroundStyle(Theme.inkSoft)
        } else {
            ForEach(Array(ceremony.cues.enumerated()), id: \.element.id) { index, cue in
                HStack(spacing: 10) {
                    Text("\(index + 1)")
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(Theme.gold)
                        .frame(width: 18, alignment: .leading)

                    Text(cue.title.isEmpty ? "Untitled cue" : cue.title)
                        .font(.subheadline)
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)

                    Spacer(minLength: 6)

                    if !cue.nameNote.isEmpty {
                        Image(systemName: "text.bubble")
                            .font(.caption2)
                            .foregroundStyle(Theme.gold)
                            .accessibilityLabel("Has a name note")
                    }

                    if !cue.reminder.isEmpty {
                        Image(systemName: "bell")
                            .font(.caption2)
                            .foregroundStyle(Theme.inkSoft)
                            .accessibilityLabel("Has a reminder")
                    }
                }
            }
        }
    }
}
