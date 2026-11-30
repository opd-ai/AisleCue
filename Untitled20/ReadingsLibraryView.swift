//
//  ReadingsLibraryView.swift
//  Untitled20
//

import SwiftUI

// MARK: - Route

/// The readings library, opened from a ceremony's menu so a passage can be
/// copied straight into one of that ceremony's cues.
struct ReadingsLibraryRoute: Hashable {
    let ceremonyID: UUID
}

// MARK: - Library

/// Every passage the officiant has kept across weddings, newest first. Tapping a
/// card opens the whole text and copies it into a cue of the open ceremony.
struct ReadingsLibraryView: View {
    let ceremonyID: UUID

    @EnvironmentObject private var store: CeremonyStore
    @State private var expandedID: UUID?
    @State private var renaming: SavedReading?
    @State private var confirmingDelete: SavedReading?
    @State private var addingPassage = false
    @State private var copying: SavedReading?
    @State private var copiedNote: String?

    private var ceremony: Ceremony {
        store.ceremonies.first(where: { $0.id == ceremonyID }) ?? Ceremony()
    }

    private var readings: [SavedReading] {
        store.readings.sorted { $0.savedAt > $1.savedAt }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                header

                if let copiedNote {
                    copiedLine(copiedNote)
                }

                if readings.isEmpty {
                    emptyCard
                } else {
                    ForEach(readings) { reading in
                        readingCard(reading)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 28)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.ivory.ignoresSafeArea())
        .navigationTitle("Readings")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $renaming) { reading in
            RenameReadingSheet(reading: reading) { title, source in
                store.renameReading(byID: reading.id, title: title, source: source)
            }
            .tint(Theme.gold)
        }
        .sheet(isPresented: $addingPassage) {
            NewReadingSheet { reading in
                store.addReading(reading)
            }
            .tint(Theme.gold)
        }
        .sheet(item: $copying) { reading in
            CopyReadingSheet(reading: reading, cues: ceremony.cues) { cue in
                copy(reading, into: cue)
            }
            .tint(Theme.gold)
        }
        .alert("Delete this passage?",
               isPresented: Binding(
                   get: { confirmingDelete != nil },
                   set: { if !$0 { confirmingDelete = nil } }
               ),
               presenting: confirmingDelete) { reading in
            Button("Delete", role: .destructive) { delete(reading) }
            Button("Cancel", role: .cancel) { }
        } message: { reading in
            Text("“\(reading.displayTitle)” is removed from the library. Cue books that already hold it keep the words.")
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .center, spacing: 12) {
                Text("Readings library")
                    .font(Theme.serif(.largeTitle, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)
                    .minimumScaleFactor(0.8)

                Spacer(minLength: 6)

                Button {
                    addingPassage = true
                } label: {
                    Image(systemName: "plus")
                        .font(.title3.weight(.semibold))
                        .foregroundStyle(Theme.gold)
                        .frame(width: 42, height: 42)
                        .background(Theme.goldSoft, in: Circle())
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Add a passage")
            }

            Text("Passages you can drop into any cue book.")
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
        .padding(.bottom, 2)
    }

    private func copiedLine(_ note: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: "checkmark.circle.fill")
                .font(.caption)
            Text(note)
                .font(.caption.weight(.semibold))
            Spacer(minLength: 0)
        }
        .foregroundStyle(Theme.gold)
        .transition(.opacity)
    }

    // MARK: - Card

    private func readingCard(_ reading: SavedReading) -> some View {
        let isExpanded = expandedID == reading.id
        let usage = store.readingUsageCount(reading)

        return VStack(alignment: .leading, spacing: 12) {
            summary(reading, isExpanded: isExpanded, usage: usage)

            if isExpanded {
                copyButton(reading)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
        .contextMenu {
            Button {
                renaming = reading
            } label: {
                Label("Rename passage", systemImage: "pencil")
            }
            Button(role: .destructive) {
                confirmingDelete = reading
            } label: {
                Label("Delete passage", systemImage: "trash")
            }
        }
    }

    private func summary(_ reading: SavedReading,
                         isExpanded: Bool,
                         usage: Int) -> some View {
        let hint = isExpanded ? "Collapses the passage" : "Shows the full passage"

        return VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(reading.displayTitle)
                    .font(Theme.serif(.title3, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .fixedSize(horizontal: false, vertical: true)

                Spacer(minLength: 6)

                usageBadge(usage)
            }

            HStack(alignment: .top, spacing: 10) {
                VStack(alignment: .leading, spacing: 8) {
                    Text(reading.uppercasedSource)
                        .font(.caption2.weight(.bold))
                        .kerning(1.3)
                        .foregroundStyle(Theme.gold)
                        .lineLimit(1)

                    if isExpanded {
                        Text(reading.trimmedScript)
                            .font(Theme.serif(.body))
                            .foregroundStyle(Theme.ink.opacity(0.86))
                            .lineSpacing(5)
                            .fixedSize(horizontal: false, vertical: true)
                    } else {
                        Text(reading.excerpt)
                            .font(.subheadline)
                            .foregroundStyle(Theme.inkSoft)
                            .lineLimit(2)
                            .lineSpacing(2)
                    }
                }

                Spacer(minLength: 0)

                Image(systemName: isExpanded ? "chevron.down" : "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.ink.opacity(0.28))
                    .padding(.top, 2)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .onTapGesture { toggle(reading) }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isButton)
        .accessibilityHint(hint)
    }

    /// How many cue books the passage appears in, the way the card states it.
    private func usageBadge(_ count: Int) -> some View {
        Text(usageText(count))
            .font(.caption.weight(.semibold))
            .foregroundStyle(count > 0 ? Theme.gold : Theme.inkSoft)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .background(count > 0 ? Theme.goldSoft : Theme.ink.opacity(0.06),
                        in: Capsule())
            .fixedSize()
    }

    private func usageText(_ count: Int) -> String {
        switch count {
        case 0: return "Not used yet"
        case 1: return "Used once"
        case 2: return "Used twice"
        default: return "Used \(count) times"
        }
    }

    private func copyButton(_ reading: SavedReading) -> some View {
        let hasCues = !ceremony.cues.isEmpty
        let hint = hasCues
            ? "Appends this passage to a cue's script"
            : "This cue book has no cues yet"

        return Button {
            copying = reading
        } label: {
            Text("Copy into a cue")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(hasCues ? Theme.gold : Theme.inkSoft)
                .padding(.horizontal, 17)
                .padding(.vertical, 9)
                .background(Theme.goldSoft, in: Capsule())
                .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .disabled(!hasCues)
        .accessibilityHint(hint)
    }

    // MARK: - Empty state

    private var emptyCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("No passages saved yet")
                .font(Theme.serif(.headline, weight: .semibold))
                .foregroundStyle(Theme.ink)

            Text("Open a cue and choose Save to readings library from its menu. The words are kept here for every ceremony after this one.")
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(2)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 18))
        .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
    }

    // MARK: - Actions

    private func toggle(_ reading: SavedReading) {
        withAnimation(.easeInOut(duration: 0.22)) {
            expandedID = expandedID == reading.id ? nil : reading.id
        }
    }

    private func copy(_ reading: SavedReading, into cue: CueCard) {
        store.mutate(ceremonyID) { ceremony in
            guard let index = ceremony.cues.firstIndex(where: { $0.id == cue.id }) else { return }
            let existing = ceremony.cues[index].script
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let passage = reading.trimmedScript
            guard !passage.isEmpty else { return }
            ceremony.cues[index].script = existing.isEmpty
                ? passage
                : existing + "\n\n" + passage
        }
        showCopied(cue.title)
    }

    private func showCopied(_ cueTitle: String) {
        let trimmed = cueTitle.trimmingCharacters(in: .whitespacesAndNewlines)
        let name = trimmed.isEmpty ? "Untitled cue" : trimmed
        let message = "Copied into “\(name)”"

        withAnimation(.easeInOut(duration: 0.2)) { copiedNote = message }

        DispatchQueue.main.asyncAfter(deadline: .now() + 2.6) {
            guard copiedNote == message else { return }
            withAnimation(.easeInOut(duration: 0.3)) { copiedNote = nil }
        }
    }

    private func delete(_ reading: SavedReading) {
        withAnimation { store.deleteReading(reading) }
        if expandedID == reading.id { expandedID = nil }
    }
}

// MARK: - Copy into a cue

/// Picks which cue of the open ceremony the passage is appended to.
struct CopyReadingSheet: View {
    let reading: SavedReading
    let cues: [CueCard]
    var onCopy: (CueCard) -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Passage") {
                    VStack(alignment: .leading, spacing: 5) {
                        Text(reading.displayTitle)
                            .font(Theme.serif(.body, weight: .semibold))
                            .foregroundStyle(Theme.ink)
                        Text(reading.uppercasedSource)
                            .font(.caption2.weight(.bold))
                            .kerning(1.2)
                            .foregroundStyle(Theme.gold)
                    }
                    .padding(.vertical, 2)
                }

                Section {
                    ForEach(Array(cues.enumerated()), id: \.element.id) { index, cue in
                        Button {
                            onCopy(cue)
                            dismiss()
                        } label: {
                            HStack(spacing: 12) {
                                Text("\(index + 1)")
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(Theme.gold)
                                    .frame(width: 24, height: 24)
                                    .overlay(Circle()
                                        .strokeBorder(Theme.gold.opacity(0.55), lineWidth: 1.1))

                                Text(cue.title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                                     ? "Untitled cue"
                                     : cue.title)
                                    .font(Theme.serif(.body))
                                    .foregroundStyle(Theme.ink)
                                    .lineLimit(1)

                                Spacer(minLength: 6)

                                Image(systemName: "chevron.right")
                                    .font(.caption2.weight(.semibold))
                                    .foregroundStyle(Theme.ink.opacity(0.28))
                            }
                        }
                        .buttonStyle(.plain)
                    }
                } header: {
                    Text("Copy into")
                } footer: {
                    Text("The passage is added to the end of that cue's script.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ivory)
            .navigationTitle("Copy into a cue")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}

// MARK: - Save from a cue

/// Keeps a cue's script in the library under a title and a source line.
struct SaveReadingSheet: View {
    let script: String
    var onSave: (String, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var title: String
    @State private var source: String

    init(cueTitle: String,
         script: String,
         source: String = "",
         onSave: @escaping (String, String) -> Void) {
        self.script = script
        self.onSave = onSave
        _title = State(initialValue: cueTitle.trimmingCharacters(in: .whitespacesAndNewlines))
        _source = State(initialValue: source)
    }

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var excerpt: String {
        script
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Passage") {
                    TextField("Title (e.g. Sonnet 116)", text: $title)
                        .font(Theme.serif(.body))
                    TextField("Source (e.g. Sonnet 116 · Shakespeare)", text: $source)
                }

                Section {
                    Text(excerpt.isEmpty ? "This cue has no script yet." : excerpt)
                        .font(Theme.serif(.body))
                        .foregroundStyle(Theme.inkSoft)
                        .lineLimit(6)
                } header: {
                    Text("Saved words")
                } footer: {
                    Text("The cue's script is kept exactly as it is written. You can add this passage to any cue later from the readings library.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ivory)
            .navigationTitle("Save to library")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(trimmedTitle,
                                source.trimmingCharacters(in: .whitespacesAndNewlines))
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(trimmedTitle.isEmpty
                              || excerpt.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
    }
}

// MARK: - Rename

struct RenameReadingSheet: View {
    let reading: SavedReading
    var onSave: (String, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var title: String
    @State private var source: String

    init(reading: SavedReading, onSave: @escaping (String, String) -> Void) {
        self.reading = reading
        self.onSave = onSave
        _title = State(initialValue: reading.title)
        _source = State(initialValue: reading.source)
    }

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Passage") {
                    TextField("Title (e.g. Sonnet 116)", text: $title)
                        .font(Theme.serif(.body))
                    TextField("Source (e.g. Sonnet 116 · Shakespeare)", text: $source)
                }
                Section {
                    Text("Only the title and source line change — the passage itself stays as it was saved.")
                        .font(.footnote)
                        .foregroundStyle(Theme.inkSoft)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ivory)
            .navigationTitle("Rename passage")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(trimmedTitle,
                                source.trimmingCharacters(in: .whitespacesAndNewlines))
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(trimmedTitle.isEmpty)
                }
            }
        }
    }
}

// MARK: - New passage

/// A passage typed or pasted into the library by hand.
struct NewReadingSheet: View {
    var onSave: (SavedReading) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var title = ""
    @State private var source = ""
    @State private var script = ""

    private var trimmedTitle: String {
        title.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Title (e.g. The Apache Blessing)", text: $title)
                        .font(Theme.serif(.body))
                    TextField("Source (e.g. Reading · Traditional)", text: $source)
                } header: {
                    Text("Passage")
                } footer: {
                    Text("The source line sits under the title on the card — the form, then the writer.")
                }

                Section("Words") {
                    ZStack(alignment: .topLeading) {
                        if script.isEmpty {
                            Text("Paste the reading here…")
                                .font(.body)
                                .foregroundStyle(.tertiary)
                                .padding(.top, 8)
                                .padding(.leading, 4)
                        }
                        TextEditor(text: $script)
                            .frame(minHeight: 160)
                            .scrollContentBackground(.hidden)
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ivory)
            .navigationTitle("New passage")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(SavedReading(title: trimmedTitle,
                                            source: source.trimmingCharacters(in: .whitespacesAndNewlines),
                                            script: script.trimmingCharacters(in: .whitespacesAndNewlines)))
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(trimmedTitle.isEmpty
                              || script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}
