//
//  CeremonyEditorView.swift
//  Untitled20
//

import SwiftUI

// MARK: - Sheet item box

private struct SheetID: Identifiable {
    let id: UUID
}

private struct RunModeSheet: Identifiable {
    let id = UUID()
    let kind: RunModeKind
}

struct CeremonyEditorView: View {
    let ceremonyID: UUID
    let initialCueID: UUID?
    /// The stack's path, so a menu item can push the ceremony's other screens.
    @Binding var path: NavigationPath

    init(ceremonyID: UUID, path: Binding<NavigationPath>, initialCueID: UUID? = nil) {
        self.ceremonyID = ceremonyID
        self.initialCueID = initialCueID
        self._path = path
    }

    @EnvironmentObject private var store: CeremonyStore
    @State private var initialCueHandled = false
    @State private var editingCueID: SheetID?
    @State private var splittingCueID: SheetID?
    @State private var showingPaste = false
    @State private var showingDetails = false
    @State private var runSheet: RunModeSheet?
    @State private var exportedBook: ExportedCueBook?
    @State private var dayPlanToShare: DayPlanShare?
    @State private var exportFailed = false
    @State private var showingTemplateSave = false
    @State private var savedTemplatePending = false
    @State private var templateSaved = false
    @State private var showingDuplicate = false
    /// The copy saved by the duplicate sheet, opened once the sheet has closed.
    @State private var duplicatedID: UUID?
    @State private var showingSearch = false
    /// The cue picked in the search screen, opened once that screen has closed.
    @State private var searchResultCueID: UUID?
    /// The cue whose script is being kept in the readings library.
    @State private var savingCueID: SheetID?
    @State private var readingSavePending = false
    @State private var readingSaved = false

    private var ceremony: Ceremony {
        store.ceremonies.first(where: { $0.id == ceremonyID }) ?? Ceremony()
    }

    private var paperworkMenuTitle: String {
        let count = ceremony.paperworkPhotos.count
        guard count > 0 else { return "Paperwork" }
        return "Paperwork · \(count) photo\(count == 1 ? "" : "s")"
    }

    var body: some View {
        List {
            Section {
                detailsHeader
            }

            if ceremony.showsDayLogistics {
                Section {
                    OnTheDayCard(ceremony: ceremony)
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 8, trailing: 16))
                }
            }

            Section {
                CeremonyNotesCard(notes: Binding(
                    get: { ceremony.coupleNotes },
                    set: { newValue in
                        store.mutate(ceremonyID) { $0.coupleNotes = newValue }
                    }
                ))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 8, trailing: 16))
            }

            Section {
                RemindMeCard(ceremony: ceremony, onSettingsChange: { eveningHour, leadMinutes in
                    store.mutate(ceremonyID) {
                        $0.eveningReminderHour = eveningHour
                        $0.startReminderLeadMinutes = leadMinutes
                    }
                    if let updated = store.ceremonies.first(where: { $0.id == ceremonyID }) {
                        rescheduleReminders(for: updated)
                    }
                }, onChange: { enabled in
                    store.mutate(ceremonyID) { $0.remindersEnabled = enabled }
                }, onArrivalReminderChange: { enabled in
                    store.mutate(ceremonyID) { $0.arrivalReminderEnabled = enabled }
                })
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 8, trailing: 16))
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

            Section {
                DayChecklistCard(
                    items: ceremony.checklist,
                    onToggle: toggleChecklistItem,
                    onAdd: addChecklistItem,
                    onRemove: removeChecklistItem
                )
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 6, trailing: 16))
            }

            Section {
                RehearsalTimingCard(
                    cues: ceremony.cues,
                    result: ceremony.rehearsal,
                    onStart: { runSheet = RunModeSheet(kind: .rehearsal) },
                    onClear: { clearTimings() }
                )
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 12, leading: 16, bottom: 10, trailing: 16))
            }

            Section {
                PostCeremonyNotesCard(notes: Binding(
                    get: { ceremony.postCeremonyNotes },
                    set: { newValue in
                        store.mutate(ceremonyID) { $0.postCeremonyNotes = newValue }
                    }
                ))
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 16, trailing: 16))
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
                    runSheet = RunModeSheet(kind: .performance)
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
                        path.append(CeremonyPeopleRoute(ceremonyID: ceremonyID))
                    } label: {
                        Label("People involved", systemImage: "person.2")
                    }
                    Button {
                        path.append(PaperworkRoute(ceremonyID: ceremonyID))
                    } label: {
                        Label(paperworkMenuTitle, systemImage: "camera.on.rectangle")
                    }
                    Button {
                        path.append(ReadingsLibraryRoute(ceremonyID: ceremonyID))
                    } label: {
                        Label("Readings library", systemImage: "scroll")
                    }
                    Button {
                        showingSearch = true
                    } label: {
                        Label("Find in cue book", systemImage: "magnifyingglass")
                    }
                    .disabled(ceremony.cues.isEmpty)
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
                    Divider()
                    Button {
                        runSheet = RunModeSheet(kind: .rehearsal)
                    } label: {
                        Label("Rehearse with timings", systemImage: "stopwatch")
                    }
                    .disabled(ceremony.cues.isEmpty)
                    Divider()
                    Button {
                        shareDayPlan()
                    } label: {
                        Label("Share day plan", systemImage: "paperplane")
                    }
                    Button {
                        exportPDF()
                    } label: {
                        Label("Share cue book as PDF", systemImage: "square.and.arrow.up")
                    }
                    .disabled(ceremony.cues.isEmpty)
                    Button {
                        showingTemplateSave = true
                    } label: {
                        Label("Save as template", systemImage: "bookmark")
                    }
                    .disabled(ceremony.cues.isEmpty)
                    Button {
                        showingDuplicate = true
                    } label: {
                        Label("Duplicate ceremony", systemImage: "doc.on.doc")
                    }
                } label: {
                    Image(systemName: "ellipsis.circle")
                }
            }
        }
        .safeAreaInset(edge: .bottom) { bottomBar }
        .fullScreenCover(item: $runSheet) { sheet in
            RunModeView(ceremonyID: ceremonyID, kind: sheet.kind)
                .environmentObject(store)
        }
        .sheet(item: $editingCueID) { item in
            CueEditSheet(
                cue: store.cueBinding(ceremonyID: ceremonyID, cueID: item.id),
                plannedStart: plannedCue(for: item.id)?.start,
                rehearsalDuration: ceremony.rehearsal?.duration(for: item.id),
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
                rescheduleReminders(for: updated)
            }
            .tint(Theme.gold)
        }
        .sheet(isPresented: $showingTemplateSave, onDismiss: templateSheetDismissed) {
            SaveTemplateSheet(ceremony: ceremony) { template in
                store.addTemplate(template)
                savedTemplatePending = true
            }
            .tint(Theme.gold)
        }
        .sheet(isPresented: $showingDuplicate, onDismiss: duplicateSheetDismissed) {
            DuplicateCeremonySheet(ceremony: ceremony) { copy in
                store.add(copy)
                duplicatedID = copy.id
            }
            .tint(Theme.gold)
        }
        .sheet(isPresented: $showingSearch, onDismiss: openSearchedCue) {
            CueSearchView(cues: ceremony.cues,
                          ceremonyTitle: ceremony.displayTitle) { cueID in
                searchResultCueID = cueID
            }
            .tint(Theme.gold)
        }
        .sheet(item: $savingCueID, onDismiss: readingSheetDismissed) { item in
            saveReadingSheet(for: item.id)
        }
        .sheet(item: $exportedBook) { book in
            ShareSheet(items: [book.url])
        }
        .sheet(item: $dayPlanToShare) { plan in
            ShareSheet(items: [plan.text])
        }
        .alert("Couldn't create the PDF", isPresented: $exportFailed) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Something went wrong while building the cue book file. Please try again.")
        }
        .alert("Template saved", isPresented: $templateSaved) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("It's now offered as a starting point when you create a new ceremony.")
        }
        .alert("Saved to the readings library", isPresented: $readingSaved) {
            Button("OK", role: .cancel) { }
        } message: {
            Text("Open the Readings library from the ceremony's menu to copy it into any cue.")
        }
        .onAppear(perform: openInitialCueIfNeeded)
    }

    private func openInitialCueIfNeeded() {
        guard !initialCueHandled, let cueID = initialCueID,
              ceremony.cues.contains(where: { $0.id == cueID }) else { return }
        initialCueHandled = true
        DispatchQueue.main.async {
            editingCueID = SheetID(id: cueID)
        }
    }

    private func templateSheetDismissed() {
        guard savedTemplatePending else { return }
        savedTemplatePending = false
        templateSaved = true
    }

    /// Keeps a cue's script in the readings library once the sheet closes.
    private func saveReadingSheet(for cueID: UUID) -> some View {
        let card = cue(by: cueID)

        return SaveReadingSheet(cueTitle: card.title, script: card.script) { title, source in
            store.addReading(SavedReading(title: title, source: source, script: card.script))
            readingSavePending = true
        }
        .tint(Theme.gold)
    }

    private func readingSheetDismissed() {
        guard readingSavePending else { return }
        readingSavePending = false
        readingSaved = true
    }

    /// Swaps the stack over to the new copy once the duplicate sheet has closed,
    /// so the cue book doesn't pop out from under it.
    private func duplicateSheetDismissed() {
        guard let id = duplicatedID else { return }
        duplicatedID = nil
        path = NavigationPath([id])
    }

    /// Opens the cue picked in the search screen once that screen has closed, so
    /// the editor never has to come up over the search.
    private func openSearchedCue() {
        guard let id = searchResultCueID else { return }
        searchResultCueID = nil
        // A beat after the search has finished dismissing, so the editor's own
        // sheet isn't asked for while the first one is still on its way out.
        DispatchQueue.main.async {
            editingCueID = SheetID(id: id)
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
        CueRowView(number: index + 1, card: cue, plannedStart: plannedStart(at: index))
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
        Button {
            savingCueID = SheetID(id: cue.id)
        } label: {
            Label("Save to readings library", systemImage: "scroll")
        }
        .disabled(cue.script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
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

    private func shareDayPlan() {
        dayPlanToShare = DayPlanShare(text: DayPlanTextBuilder.makePlan(for: ceremony))
    }

    private func exportPDF() {
        guard let url = CueBookPDFBuilder().makePDF(for: ceremony) else {
            exportFailed = true
            return
        }
        exportedBook = ExportedCueBook(url: url)
    }

    private func clearTimings() {
        store.mutate(ceremonyID) { $0.rehearsal = nil }
    }

    /// Ceremony details or reminder settings may have changed. Reconcile all
    /// three notification requests, preserving whichever reminders are enabled.
    private func rescheduleReminders(for ceremony: Ceremony) {
        Task { await CeremonyReminders.schedule(for: ceremony) }
    }

    private func toggleChecklistItem(_ id: UUID) {
        store.mutate(ceremonyID) { ceremony in
            guard let index = ceremony.checklist.firstIndex(where: { $0.id == id }) else { return }
            ceremony.checklist[index].isReady.toggle()
        }
    }

    private func addChecklistItem(_ title: String) {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        store.mutate(ceremonyID) { $0.checklist.append(ChecklistItem(title: trimmed)) }
    }

    private func removeChecklistItem(_ id: UUID) {
        store.mutate(ceremonyID) { $0.checklist.removeAll { $0.id == id } }
    }

    private func cue(by id: UUID) -> CueCard {
        ceremony.cues.first(where: { $0.id == id }) ?? CueCard(title: "", script: "")
    }

    /// The running order: when each cue should start, from the ceremony's start
    /// time plus the rehearsal timings or the per-cue estimates.
    private var plan: [PlannedCue] {
        CueSchedule.plan(for: ceremony)
    }

    private func plannedStart(at index: Int) -> Date? {
        let plan = self.plan
        guard plan.indices.contains(index) else { return nil }
        return plan[index].start
    }

    private func plannedCue(for cueID: UUID) -> PlannedCue? {
        plan.first { $0.cueID == cueID }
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
    /// When the ceremony's running order says this cue should start.
    var plannedStart: Date? = nil

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(number)")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Theme.gold)
                .frame(width: 28, height: 28)
                .overlay(Circle().strokeBorder(Theme.gold.opacity(0.6), lineWidth: 1.2))
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(card.title.isEmpty ? "Untitled cue" : card.title)
                        .font(Theme.serif(.headline, weight: .semibold))
                        .foregroundStyle(Theme.ink)

                    Spacer(minLength: 8)

                    if let plannedStart {
                        plannedTime(plannedStart)
                    }
                }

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

    /// The clock time this cue is planned to start, as a glance down the book.
    private func plannedTime(_ start: Date) -> some View {
        let label = CueSchedule.clockLabel(for: start)

        return HStack(spacing: 4) {
            Image(systemName: "clock")
                .font(.caption2.weight(.bold))
                .foregroundStyle(Theme.gold.opacity(0.85))
            Text(label)
                .font(.system(.caption, design: .rounded, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(Theme.inkSoft)
        }
        .fixedSize()
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Planned for \(label)")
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
    /// When the running order has this cue starting.
    var plannedStart: Date? = nil
    /// What the last rehearsal measured for this cue, if anything.
    var rehearsalDuration: TimeInterval? = nil
    var onDelete: () -> Void

    @Environment(\.dismiss) private var dismiss

    @EnvironmentObject private var store: CeremonyStore

    @State private var showingSaveToLibrary = false

    private var hasScript: Bool {
        !cue.script.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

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
                plannedTimeSection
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
                ToolbarItem(placement: .topBarLeading) {
                    Menu {
                        Button {
                            showingSaveToLibrary = true
                        } label: {
                            Label("Save to readings library", systemImage: "scroll")
                        }
                        .disabled(!hasScript)
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .accessibilityLabel("Cue actions")
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .sheet(isPresented: $showingSaveToLibrary) {
                SaveReadingSheet(cueTitle: cue.title, script: cue.script) { title, source in
                    store.addReading(SavedReading(title: title,
                                                  source: source,
                                                  script: cue.script))
                }
                .tint(Theme.gold)
            }
        }
    }

    // MARK: - Planned time

    /// The cue's place in the running order, and the length it is planned to run
    /// for: measured in rehearsal, set by hand, or guessed from the script.
    private var plannedTimeSection: some View {
        Section("Planned time") {
            if let plannedStart {
                LabeledContent("Starts", value: CueSchedule.clockLabel(for: plannedStart))
            }

            if let rehearsalDuration {
                LabeledContent("From rehearsal", value: DurationFormat.clock(rehearsalDuration))
                Text("Rehearsal timings set the running order. Clear them on the ceremony screen to plan from your own estimates.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                Stepper(value: estimateMinutes, in: 0...90) {
                    HStack {
                        Text("Length")
                        Spacer()
                        Text(DurationFormat.clock(effectiveEstimate))
                            .monospacedDigit()
                            .foregroundStyle(.secondary)
                    }
                }

                if cue.estimatedDuration == nil {
                    Text("Suggested from the length of the script. Adjust it to plan when this cue should start.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } else {
                    Button("Use the suggested length") {
                        cue.estimatedDuration = nil
                    }
                    .font(.footnote.weight(.semibold))
                }
            }
        }
    }

    /// The length the running order will use for this cue.
    private var effectiveEstimate: TimeInterval {
        cue.estimatedDuration ?? CueSchedule.suggestedLength(for: cue)
    }

    /// Whole minutes for the stepper, saved back on the cue as seconds.
    private var estimateMinutes: Binding<Int> {
        Binding(
            get: { Int((effectiveEstimate / 60).rounded()) },
            set: { cue.estimatedDuration = TimeInterval(max(0, $0) * 60) }
        )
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