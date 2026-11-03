//
//  CeremonyEditorView.swift
//  Untitled20
//

import SwiftUI

// MARK: - Sheet item box

private struct SheetID: Identifiable {
    let id: UUID
}

struct CeremonyEditorView: View {
    let ceremonyID: UUID

    @EnvironmentObject private var store: CeremonyStore
    @State private var editingCueID: SheetID?
    @State private var splittingCueID: SheetID?
    @State private var showingPaste = false
    @State private var showingDetails = false
    @State private var showingRun = false

    private var ceremony: Ceremony {
        store.ceremonies.first(where: { $0.id == ceremonyID }) ?? Ceremony()
    }

    var body: some View {
        List {
            Section {
                detailsHeader
            }

            Section {
                ForEach(Array(ceremony.cues.enumerated()), id: \.element.id) { index, cue in
                    cueRow(index: index, cue: cue)
                }
                .onMove(perform: moveCues)
                .onDelete(perform: deleteCues)

                if ceremony.cues.isEmpty {
                    Text("Paste your full script to break it into cue cards, or add cues one by one.")
                        .font(.subheadline)
                        .foregroundStyle(Theme.inkSoft)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }

                Button {
                    addCue()
                } label: {
                    Label("Add cue", systemImage: "plus")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.gold)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .strokeBorder(Theme.gold.opacity(0.5),
                                              style: StrokeStyle(lineWidth: 1.4, dash: [5, 4]))
                        )
                }
                .buttonStyle(.plain)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.ivory)
        .navigationTitle(ceremony.displayTitle)
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarLeading) { EditButton() }
            ToolbarItem(placement: .topBarTrailing) {
                Button {
                    showingRun = true
                } label: {
                    Label("Run", systemImage: "play.circle.fill")
                        .foregroundStyle(Theme.gold)
                }
                .disabled(ceremony.cues.isEmpty)
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        showingDetails = true
                    } label: {
                        Label("Edit details", systemImage: "pencil")
                    }
                    Button {
                        showingPaste = true
                    } label: {
                        Label("Paste script", systemImage: "doc.on.clipboard")
                    }
                    Button {
                        addCue()
                    } label: {
                        Label("Add cue", systemImage: "plus")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .safeAreaInset(edge: .bottom) { bottomBar }
        .fullScreenCover(isPresented: $showingRun) {
            RunModeView(ceremonyID: ceremonyID)
                .environmentObject(store)
        }
        .sheet(item: $editingCueID) { item in
            CueEditSheet(
                cue: store.cueBinding(ceremonyID: ceremonyID, cueID: item.id),
                onDelete: {
                    store.mutate(ceremonyID) { $0.cues.removeAll { $0.id == item.id } }
                }
            )
            .tint(Theme.gold)
        }
        .sheet(item: $splittingCueID) { item in
            SplitSheet(card: cue(by: item.id)) { top, bottom in
                applySplit(id: item.id, top: top, bottom: bottom)
            }
            .tint(Theme.gold)
        }
        .sheet(isPresented: $showingPaste) {
            PasteScriptSheet { cards in
                store.mutate(ceremonyID) { $0.cues.append(contentsOf: cards) }
            }
            .tint(Theme.gold)
        }
        .sheet(isPresented: $showingDetails) {
            CeremonyDetailSheet(ceremony: ceremony) { updated in
                store.upsert(updated)
            }
            .tint(Theme.gold)
        }
    }

    // MARK: - Bottom bar

    private var detailsHeader: some View {
        Button {
            showingDetails = true
        } label: {
            HStack {
                Text(ceremony.metadataLine)
                    .font(.subheadline)
                    .foregroundStyle(Theme.inkSoft)
                Spacer()
                Label("Edit", systemImage: "pencil")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.gold)
            }
        }
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
    }

    private func cueRow(index: Int, cue: CueCard) -> some View {
        CueRowView(number: index + 1, card: cue)
            .listRowBackground(Color.clear)
            .listRowSeparator(.hidden)
            .listRowInsets(EdgeInsets(top: 6, leading: 16, bottom: 6, trailing: 16))
            .contentShape(Rectangle())
            .onTapGesture { editingCueID = SheetID(id: cue.id) }
            .contextMenu { cueMenu(index: index, cue: cue) }
    }

    @ViewBuilder
    private func cueMenu(index: Int, cue: CueCard) -> some View {
        Button {
            editingCueID = SheetID(id: cue.id)
        } label: {
            Label("Edit cue", systemImage: "square.and.pencil")
        }
        Button {
            splittingCueID = SheetID(id: cue.id)
        } label: {
            Label("Split into two cues", systemImage: "rectangle.split.2x1")
        }
        if index < ceremony.cues.count - 1 {
            Button {
                mergeWithNext(at: index)
            } label: {
                Label("Merge with next cue", systemImage: "rectangle.compress.vertical")
            }
        }
        Divider()
        Button(role: .destructive) {
            store.mutate(ceremonyID) { $0.cues.removeAll { $0.id == cue.id } }
        } label: {
            Label("Delete cue", systemImage: "trash")
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 10) {
            Button {
                showingPaste = true
            } label: {
                Label("Paste script", systemImage: "doc.on.clipboard")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.gold)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(Theme.goldSoft, in: Capsule())
            }
            .buttonStyle(.plain)

            Button {
                addCue()
            } label: {
                Label("Add cue", systemImage: "plus")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(Theme.gold, in: Capsule())
            }
            .buttonStyle(.plain)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    // MARK: - Actions

    private func cue(by id: UUID) -> CueCard {
        ceremony.cues.first(where: { $0.id == id }) ?? CueCard(title: "", script: "")
    }

    private func addCue() {
        let card = CueCard(title: "Cue \(ceremony.cues.count + 1)", script: "")
        store.mutate(ceremonyID) { $0.cues.append(card) }
        editingCueID = SheetID(id: card.id)
    }

    private func moveCues(_ offsets: IndexSet, _ destination: Int) {
        store.mutate(ceremonyID) {
            $0.cues.move(fromOffsets: offsets, toOffset: destination)
        }
    }

    private func deleteCues(_ offsets: IndexSet) {
        store.mutate(ceremonyID) { $0.cues.remove(atOffsets: offsets) }
    }

    private func mergeWithNext(at index: Int) {
        store.mutate(ceremonyID) { ceremony in
            guard index + 1 < ceremony.cues.count else { return }
            let first = ceremony.cues[index]
            let second = ceremony.cues[index + 1]
            let merged = CueCard(
                title: second.title.isEmpty
                    ? first.title
                    : "\(first.title) & \(second.title)",
                script: [first.script, second.script]
                    .filter { !$0.isEmpty }
                    .joined(separator: "\n\n"),
                nameNote: [first.nameNote, second.nameNote]
                    .filter { !$0.isEmpty }
                    .joined(separator: " · "),
                reminder: [first.reminder, second.reminder]
                    .filter { !$0.isEmpty }
                    .joined(separator: " · ")
            )
            ceremony.cues.replaceSubrange(index...index + 1, with: [merged])
        }
    }

    private func applySplit(id: UUID, top: String, bottom: String) {
        store.mutate(ceremonyID) { ceremony in
            guard let index = ceremony.cues.firstIndex(where: { $0.id == id }) else { return }
            let original = ceremony.cues[index]
            var first = original
            first.script = top.trimmingCharacters(in: .whitespacesAndNewlines)
            var second = CueCard(title: original.title, script: bottom)
            second.nameNote = original.nameNote
            second.reminder = original.reminder
            ceremony.cues.replaceSubrange(index...index, with: [first, second])
        }
    }
}

// MARK: - Cue row

struct CueRowView: View {
    let number: Int
    let card: CueCard

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Theme.gold)
                .frame(width: 28, height: 28)
                .overlay(Circle().strokeBorder(Theme.gold.opacity(0.6), lineWidth: 1.2))
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 8) {
                Text(card.title.isEmpty ? "Untitled cue" : card.title)
                    .font(Theme.serif(.headline, weight: .semibold))
                    .foregroundStyle(Theme.ink)

                if !card.script.isEmpty {
                    Text(card.script)
                        .font(.body)
                        .foregroundStyle(Theme.ink.opacity(0.8))
                        .lineSpacing(4)
                }

                if !card.nameNote.isEmpty {
                    annotation(icon: "text.bubble", text: card.nameNote)
                        .foregroundStyle(Theme.gold)
                        .background(Theme.goldSoft, in: Capsule())
                }

                if !card.reminder.isEmpty {
                    annotation(icon: "bell", text: card.reminder)
                        .foregroundStyle(Theme.inkSoft)
                        .background(Theme.ink.opacity(0.06), in: Capsule())
                }
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }

    private func annotation(icon: String, text: String) -> some View {
        HStack(spacing: 6) {
            Image(systemName: icon)
                .font(.caption2)
            Text(text)
                .font(.subheadline)
                .lineLimit(2)
        }
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
    }
}

// MARK: - Cue edit sheet

struct CueEditSheet: View {
    @Binding var cue: CueCard
    var onDelete: () -> Void

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("Cue") {
                    TextField("Section title (e.g. Welcome)", text: $cue.title)
                        .font(Theme.serif(.body))
                    scriptEditor
                }
                Section("Notes") {
                    TextField("Phonetic name note (e.g. Saoirse = SUR-sha)", text: $cue.nameNote)
                    TextField("Reminder (e.g. Hand mic to reader)", text: $cue.reminder)
                }
                Section {
                    Button(role: .destructive) {
                        onDelete()
                        dismiss()
                    } label: {
                        Label("Delete cue", systemImage: "trash")
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ivory)
            .navigationTitle("Edit cue")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
    }

    private var scriptEditor: some View {
        ZStack(alignment: .topLeading) {
            if cue.script.isEmpty {
                Text("Spoken script…")
                    .font(.body)
                    .foregroundStyle(.tertiary)
                    .padding(.top, 8)
                    .padding(.leading, 4)
            }
            TextEditor(text: $cue.script)
                .frame(minHeight: 180)
                .scrollContentBackground(.hidden)
        }
    }
}

// MARK: - Split sheet

struct SplitSheet: View {
    var onSplit: (String, String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var top: String
    @State private var bottom: String

    init(card: CueCard, onSplit: @escaping (String, String) -> Void) {
        self.onSplit = onSplit
        let proposal = ScriptParser.splitProposal(card.script)
        _top = State(initialValue: proposal.top)
        _bottom = State(initialValue: proposal.bottom)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Top cue") {
                    TextEditor(text: $top)
                        .frame(minHeight: 130)
                        .scrollContentBackground(.hidden)
                }
                Section("Bottom cue") {
                    TextEditor(text: $bottom)
                        .frame(minHeight: 130)
                        .scrollContentBackground(.hidden)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ivory)
            .navigationTitle("Split cue")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Split") {
                        onSplit(top, bottom)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(top.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                              || bottom.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
            }
        }
    }
}

// MARK: - Paste script sheet

struct PasteScriptSheet: View {
    var onAdd: ([CueCard]) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""

    private var parsed: [CueCard] { ScriptParser.parse(text) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    ZStack(alignment: .topLeading) {
                        if text.isEmpty {
                            Text("Paste or type the full ceremony script here…\n\nLeave a blank line between sections. A short line on its own becomes the cue's section title.")
                                .font(.subheadline)
                                .foregroundStyle(.tertiary)
                                .padding(.top, 8)
                                .padding(.leading, 4)
                        }
                        TextEditor(text: $text)
                            .frame(minHeight: 260)
                            .scrollContentBackground(.hidden)
                    }
                }
                Section {
                    Text("\(parsed.count) cue\(parsed.count == 1 ? "" : "s") will be created")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.gold)
                    Button {
                        onAdd(parsed)
                        dismiss()
                    } label: {
                        Text("Add to cue book")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 10)
                            .background(Theme.gold, in: Capsule())
                    }
                    .buttonStyle(.plain)
                    .disabled(parsed.isEmpty)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ivory)
            .navigationTitle("Paste script")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
    }
}