//
//  CeremoniesHomeView.swift
//  Untitled20
//

import SwiftUI

/// Where the ceremonies home can navigate besides into a ceremony.
enum HomeRoute: Hashable {
    case library
    case calendar
}

private struct HomeCueRoute: Hashable {
    let ceremonyID: UUID
    let cueID: UUID
}

private enum HomeSearchResult: Identifiable {
    case ceremony(Ceremony)
    case cue(Ceremony, CueCard, String)

    var id: String {
        switch self {
        case .ceremony(let ceremony): return "ceremony-\(ceremony.id)"
        case .cue(_, let cue, _): return "cue-\\(cue.id)"
        }
    }
}

struct CeremoniesHomeView: View {
    @EnvironmentObject private var store: CeremonyStore
    @State private var searchText = ""
    @State private var path = NavigationPath()
    @State private var showingNew = false
    @State private var showingPast = false
    @State private var hasSetPastExpansion = false
    @State private var runCeremony: Ceremony?

    private var isSearching: Bool { !searchText.isEmpty }

    /// Couple and venue matches stay as ceremony cards; cue matches show the
    /// ceremony, cue title and a short excerpt from the matching field.
    private var searchResults: [HomeSearchResult] {
        let term = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !term.isEmpty else { return [] }

        return store.sortedForDisplay().flatMap { ceremony in
            var results: [HomeSearchResult] = []
            if ceremony.coupleNames.localizedCaseInsensitiveContains(term)
                || ceremony.venue.localizedCaseInsensitiveContains(term) {
                results.append(.ceremony(ceremony))
            }

            let hits = CueSearch.hits(in: ceremony.cues, query: term)
            for hit in hits {
                guard let cue = ceremony.cues.first(where: { $0.id == hit.cueID }) else { continue }
                let excerpt = hit.titleMatches ? hit.title : (hit.lines.first?.text ?? hit.title)
                results.append(.cue(ceremony, cue, excerpt))
            }
            return results
        }
    }

    var body: some View {
        NavigationStack(path: $path) {
            ZStack {
                Theme.ivory.ignoresSafeArea()

                if store.ceremonies.isEmpty {
                    ContentUnavailableView(
                        "No ceremonies yet",
                        systemImage: "book.closed",
                        description: Text("Create a ceremony to start building its cue book.")
                    )
                } else if isSearching && searchResults.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    ceremonyList
                }
            }
            .navigationTitle("AisleCue")
            .searchable(text: $searchText,
                        placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "Search ceremonies")
            .toolbar {
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        path.append(HomeRoute.calendar)
                    } label: {
                        Image(systemName: "calendar")
                    }
                    .accessibilityLabel("Ceremony calendar")

                    Button {
                        path.append(HomeRoute.library)
                    } label: {
                        Label("Template library", systemImage: "books.vertical")
                    }
                    .accessibilityLabel("Template library")
                }
            }
            .navigationDestination(for: UUID.self) { id in
                CeremonyEditorView(ceremonyID: id, path: $path)
            }
            .navigationDestination(for: HomeCueRoute.self) { route in
                CeremonyEditorView(ceremonyID: route.ceremonyID,
                                   path: $path,
                                   initialCueID: route.cueID)
            }
            .navigationDestination(for: HomeRoute.self) { route in
                switch route {
                case .library:
                    TemplateLibraryView()
                case .calendar:
                    CeremonyCalendarView(path: $path)
                }
            }
            .navigationDestination(for: CeremonyPeopleRoute.self) { route in
                PeopleView(ceremonyID: route.ceremonyID)
            }
            .navigationDestination(for: PaperworkRoute.self) { route in
                PaperworkView(ceremonyID: route.ceremonyID)
            }
            .navigationDestination(for: ReadingsLibraryRoute.self) { route in
                ReadingsLibraryView(ceremonyID: route.ceremonyID)
            }
            .navigationDestination(for: TemplateRoute.self) { route in
                if let template = store.allTemplates.first(where: { $0.id == route.id }) {
                    TemplatePreviewView(template: template) { ceremony in
                        startFromTemplate(ceremony)
                    }
                } else {
                    ContentUnavailableView(
                        "Template not found",
                        systemImage: "bookmark.slash",
                        description: Text("It may have been deleted since you opened this screen.")
                    )
                    .background(Theme.ivory)
                }
            }
            .safeAreaInset(edge: .bottom) { newCeremonyButton }
            .sheet(isPresented: $showingNew) {
                NewCeremonyView { ceremony in
                    store.add(ceremony)
                    path.append(ceremony.id)
                }
                .environmentObject(store)
            }
            .fullScreenCover(item: $runCeremony) { ceremony in
                RunModeView(ceremonyID: ceremony.id)
                    .environmentObject(store)
            }
        }
        .tint(Theme.gold)
    }

    /// Adds a ceremony built from a template and takes the officiant straight
    /// into its cue book, closing the library screens behind it.
    private func startFromTemplate(_ ceremony: Ceremony) {
        store.add(ceremony)
        path = NavigationPath([ceremony.id])
    }

    private var ceremonyList: some View {
        List {
            if isSearching {
                ForEach(searchResults) { result in
                    switch result {
                    case .ceremony(let ceremony):
                        ceremonyRow(ceremony)
                    case .cue(let ceremony, let cue, let excerpt):
                        cueSearchRow(ceremony: ceremony, cue: cue, excerpt: excerpt)
                    }
                }
            } else {
                TimelineView(.periodic(from: .now, by: 60)) { context in
                    if let ceremony = nextUpCeremony(at: context.date) {
                        nextUpCard(ceremony, now: context.date)
                    }
                }
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 10, leading: 16, bottom: 8, trailing: 16))

                ForEach(store.upcomingCeremonies) { ceremony in
                    ceremonyRow(ceremony)
                }

                if !store.pastCeremonies.isEmpty {
                    pastSection
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
        .onAppear {
            guard !hasSetPastExpansion else { return }
            hasSetPastExpansion = true
            // With nothing ahead, the archive starts open so the list isn't a
            // lone collapsed header.
            if store.upcomingCeremonies.isEmpty && !store.pastCeremonies.isEmpty {
                showingPast = true
            }
        }
    }

    // MARK: - Next up

    private func nextUpCeremony(at now: Date) -> Ceremony? {
        store.upcomingCeremonies.first { $0.scheduledStart > now }
    }

    private func nextUpCard(_ ceremony: Ceremony, now: Date) -> some View {
        HStack(spacing: 12) {
            Button {
                path.append(ceremony.id)
            } label: {
                VStack(alignment: .leading, spacing: 9) {
                    HStack(spacing: 6) {
                        Image(systemName: "calendar.badge.clock")
                            .font(.caption.weight(.semibold))
                        Text("NEXT UP")
                            .font(.caption.weight(.bold))
                            .tracking(1.1)
                        Spacer(minLength: 4)
                        Text(countdownLabel(for: ceremony, now: now))
                            .font(.caption.weight(.semibold))
                            .padding(.horizontal, 9)
                            .padding(.vertical, 5)
                            .background(Theme.goldSoft, in: Capsule())
                    }
                    .foregroundStyle(Theme.gold)

                    Text(ceremony.displayTitle)
                        .font(Theme.serif(.title2, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)

                    HStack(spacing: 12) {
                        Label(ceremony.dateText, systemImage: "calendar")
                        Label(ceremony.timeText, systemImage: "clock")
                    }
                    .font(.subheadline.weight(.medium))
                    .foregroundStyle(Theme.inkSoft)
                    .lineLimit(1)

                    Label(
                        ceremony.venue.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                            ? "Venue to be confirmed"
                            : ceremony.venue,
                        systemImage: "mappin.and.ellipse"
                    )
                    .font(.subheadline)
                    .foregroundStyle(Theme.inkSoft)
                    .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Open \(ceremony.displayTitle), \(ceremony.dateText) at \(ceremony.timeText)")

            Button {
                runCeremony = ceremony
            } label: {
                VStack(spacing: 5) {
                    Image(systemName: "play.fill")
                        .font(.headline)
                    Text("Run")
                        .font(.caption.weight(.bold))
                }
                .foregroundStyle(.white)
                .frame(width: 58, height: 58)
                .background(Theme.gold, in: RoundedRectangle(cornerRadius: 16))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Run \(ceremony.displayTitle)")
        }
        .padding(16)
        .background(Theme.card, in: RoundedRectangle(cornerRadius: 18))
        .overlay {
            RoundedRectangle(cornerRadius: 18)
                .stroke(Theme.gold.opacity(0.2), lineWidth: 1)
        }
        .shadow(color: .black.opacity(0.06), radius: 7, y: 3)
    }

    private func countdownLabel(for ceremony: Ceremony, now: Date) -> String {
        let calendar = Calendar.current
        let dayCount = calendar.dateComponents(
            [.day],
            from: calendar.startOfDay(for: now),
            to: calendar.startOfDay(for: ceremony.scheduledStart)
        ).day ?? 0

        switch dayCount {
        case 0: return "Today"
        case 1: return "Tomorrow"
        default: return "In \(dayCount) days"
        }
    }

    // MARK: - Past ceremonies

    private var pastSection: some View {
        Section {
            if showingPast {
                ForEach(store.pastCeremonies) { ceremony in
                    ceremonyRow(ceremony, isPast: true)
                }
            }
        } header: {
            pastSectionHeader
        }
    }

    private var pastSectionHeader: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.22)) { showingPast.toggle() }
        } label: {
            HStack(spacing: 8) {
                Image(systemName: showingPast ? "chevron.down" : "chevron.right")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Theme.ink.opacity(0.35))
                    .frame(width: 11)

                Text("Past ceremonies")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.inkSoft)

                Text("\(store.pastCeremonies.count)")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Theme.gold)
                    .padding(.horizontal, 7)
                    .padding(.vertical, 2)
                    .background(Theme.goldSoft, in: Capsule())

                Spacer(minLength: 0)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .contentShape(Rectangle())
            .padding(.vertical, 6)
        }
        .buttonStyle(.plain)
        .textCase(nil)
        .accessibilityLabel("Past ceremonies")
        .accessibilityValue("\(store.pastCeremonies.count)")
        .accessibilityHint(showingPast ? "Collapse" : "Expand")
    }

    // MARK: - Rows

    @ViewBuilder
    private func ceremonyRow(_ ceremony: Ceremony, isPast: Bool = false) -> some View {
        if isPast {
            ceremonyRowButton(ceremony, isPast: true)
                .contextMenu {
                    Button {
                        moveToUpcoming(ceremony)
                    } label: {
                        Label("Move to upcoming", systemImage: "arrow.up.to.line")
                    }
                }
        } else {
            ceremonyRowButton(ceremony, isPast: false)
        }
    }

    private func ceremonyRowButton(_ ceremony: Ceremony, isPast: Bool) -> some View {
        Button {
            path.append(ceremony.id)
        } label: {
            CeremonyCardView(ceremony: ceremony, isArchived: isPast)
        }
        .buttonStyle(.plain)
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button(role: .destructive) {
                CeremonyReminders.cancel(for: ceremony.id)
                withAnimation { store.delete(ceremony) }
            } label: {
                Label("Delete", systemImage: "trash")
            }
        }
        .swipeActions(edge: .leading) {
            if isPast {
                Button {
                    moveToUpcoming(ceremony)
                } label: {
                    Label("Move to upcoming", systemImage: "arrow.up.to.line")
                }
                .tint(Theme.gold)
            }
        }
    }

    private func cueSearchRow(ceremony: Ceremony, cue: CueCard, excerpt: String) -> some View {
        Button {
            path.append(HomeCueRoute(ceremonyID: ceremony.id, cueID: cue.id))
        } label: {
            HStack(alignment: .top, spacing: 12) {
                Image(systemName: "text.book.closed")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.gold)
                    .frame(width: 30, height: 30)
                    .background(Theme.goldSoft, in: Circle())

                VStack(alignment: .leading, spacing: 5) {
                    Text(CueSearch.highlighted(ceremony.displayTitle, term: searchText))
                        .font(Theme.serif(.headline, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)

                    Text(CueSearch.highlighted(cue.title.isEmpty ? "Untitled cue" : cue.title,
                                               term: searchText))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(Theme.gold)
                        .lineLimit(1)

                    Text(CueSearch.highlighted(excerpt, term: searchText))
                        .font(.subheadline)
                        .foregroundStyle(Theme.inkSoft)
                        .lineLimit(2)

                    Text(ceremony.metadataLine)
                        .font(.caption)
                        .foregroundStyle(Theme.inkSoft.opacity(0.8))
                        .lineLimit(1)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.ink.opacity(0.25))
                    .padding(.top, 8)
            }
            .padding(14)
            .background(Theme.card, in: RoundedRectangle(cornerRadius: 14))
            .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
        .accessibilityLabel("Open \(ceremony.displayTitle), cue \(cue.title)")
        .accessibilityHint("Opens this cue for editing")
    }

    private func moveToUpcoming(_ ceremony: Ceremony) {
        withAnimation { store.moveToUpcoming(ceremony) }
    }

    private var newCeremonyButton: some View {
        HStack {
            Spacer()
            Button {
                showingNew = true
            } label: {
                Label("New ceremony", systemImage: "plus")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .padding(.horizontal, 22)
                    .padding(.vertical, 13)
                    .background(Theme.gold, in: Capsule())
                    .shadow(color: Theme.gold.opacity(0.35), radius: 8, y: 4)
            }
            Spacer()
        }
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }
}

// MARK: - Ceremony card

struct CeremonyCardView: View {
    let ceremony: Ceremony
    /// A ceremony whose day has passed sits in the archive: the card keeps its
    /// layout but drops the gold so it reads as history.
    var isArchived: Bool = false

    var body: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(isArchived ? Theme.ink.opacity(0.18) : Theme.gold)
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 7) {
                Text(ceremony.displayTitle)
                    .font(Theme.serif(.title3, weight: .semibold))
                    .foregroundStyle(isArchived ? Theme.ink.opacity(0.72) : Theme.ink)
                    .lineLimit(1)

                Text(ceremony.metadataLine)
                    .font(.subheadline)
                    .foregroundStyle(Theme.inkSoft)
                    .lineLimit(1)

                Text(ceremony.cueCountText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(isArchived ? Theme.inkSoft : Theme.gold)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(isArchived ? Theme.ink.opacity(0.06) : Theme.goldSoft, in: Capsule())
            }
            .padding(.vertical, 14)
            .padding(.horizontal, 14)
            .frame(maxWidth: .infinity, alignment: .leading)

            Image(systemName: "chevron.right")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(Theme.ink.opacity(0.3))
                .padding(.trailing, 12)
        }
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
    }
}

// MARK: - New ceremony sheet

struct NewCeremonyView: View {
    var preselectedTemplateID: UUID?
    var onCreate: (Ceremony) -> Void

    @EnvironmentObject private var store: CeremonyStore
    @Environment(\.dismiss) private var dismiss
    @State private var coupleNames = ""
    @State private var venue = ""
    @State private var date = Calendar.current.date(byAdding: .day, value: 14, to: Date()) ?? Date()
    @State private var startTime = Ceremony.defaultStartTime
    @State private var selectedTemplateID: UUID?

    init(preselectedTemplateID: UUID? = nil, onCreate: @escaping (Ceremony) -> Void) {
        self.preselectedTemplateID = preselectedTemplateID
        self.onCreate = onCreate
        _selectedTemplateID = State(initialValue: preselectedTemplateID)
    }

    private var selectedTemplate: CeremonyTemplate? {
        guard let selectedTemplateID else { return nil }
        return store.allTemplates.first(where: { $0.id == selectedTemplateID })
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
                    templateStrip
                } header: {
                    Text("Start from")
                } footer: {
                    Text("A template fills the cue book with the usual sections and placeholder wording you can rewrite. Save your own from any ceremony's menu.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ivory)
            .navigationTitle("New ceremony")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Create") {
                        var ceremony = Ceremony(
                            coupleNames: coupleNames.trimmingCharacters(in: .whitespaces),
                            venue: venue.trimmingCharacters(in: .whitespaces),
                            date: date,
                            startTime: startTime
                        )
                        ceremony.cues = selectedTemplate?.freshCues() ?? []
                        onCreate(ceremony)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(coupleNames.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .tint(Theme.gold)
    }

    // MARK: - Start from

    private var templateStrip: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(alignment: .top, spacing: 12) {
                    Button {
                        select(nil)
                    } label: {
                        TemplateChoiceCard(
                            name: "Empty book",
                            summary: "Start with a blank page and write the ceremony yourself.",
                            sectionList: "",
                            badge: "Blank",
                            icon: "book.closed",
                            isSelected: selectedTemplateID == nil
                        )
                    }
                    .buttonStyle(.plain)
                    .id("empty-book")

                    ForEach(store.allTemplates) { template in
                        templateCard(template)
                            .id(template.id)
                    }
                }
                .padding(.vertical, 6)
                .padding(.horizontal, 2)
            }
            .onAppear {
                guard let preselectedTemplateID else { return }
                DispatchQueue.main.async {
                    proxy.scrollTo(preselectedTemplateID, anchor: .center)
                }
            }
        }
        .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
        .listRowBackground(Color.clear)
    }

    @ViewBuilder
    private func templateCard(_ template: CeremonyTemplate) -> some View {
        if template.isBuiltIn {
            templateButton(template)
        } else {
            templateButton(template)
                .contextMenu {
                    Button(role: .destructive) {
                        if selectedTemplateID == template.id { selectedTemplateID = nil }
                        withAnimation { store.deleteTemplate(template) }
                    } label: {
                        Label("Delete template", systemImage: "trash")
                    }
                }
        }
    }

    private func templateButton(_ template: CeremonyTemplate) -> some View {
        Button {
            select(template.id)
        } label: {
            TemplateChoiceCard(
                name: template.name,
                summary: template.summary,
                sectionList: template.sectionListText,
                badge: template.isBuiltIn
                    ? template.cueCountText
                    : "Saved · \(template.cueCountText)",
                icon: template.isBuiltIn ? "book" : "bookmark",
                isSelected: selectedTemplateID == template.id
            )
        }
        .buttonStyle(.plain)
    }

    private func select(_ id: UUID?) {
        withAnimation(.easeInOut(duration: 0.18)) { selectedTemplateID = id }
    }
}

// MARK: - Edit ceremony details sheet

struct CeremonyDetailSheet: View {
    let ceremony: Ceremony
    var onSave: (Ceremony) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var coupleNames = ""
    @State private var venue = ""
    @State private var date = Date()
    @State private var startTime = Date()
    @State private var venueAddress = ""
    @State private var hasArrivalTime = false
    @State private var arrivalTime = Date()
    @State private var plannerName = ""
    @State private var plannerPhone = ""
    @State private var accessNotes = ""

    init(ceremony: Ceremony, onSave: @escaping (Ceremony) -> Void) {
        self.ceremony = ceremony
        self.onSave = onSave
        _coupleNames = State(initialValue: ceremony.coupleNames)
        _venue = State(initialValue: ceremony.venue)
        _date = State(initialValue: ceremony.date)
        _startTime = State(initialValue: ceremony.startTime)
        _venueAddress = State(initialValue: ceremony.venueAddress)
        _hasArrivalTime = State(initialValue: ceremony.arrivalTime != nil)
        _arrivalTime = State(initialValue: ceremony.arrivalTime
            ?? CeremonyDetailSheet.suggestedArrival(from: ceremony.startTime))
        _plannerName = State(initialValue: ceremony.plannerName)
        _plannerPhone = State(initialValue: ceremony.plannerPhone)
        _accessNotes = State(initialValue: ceremony.accessNotes)
    }

    /// Arriving a little before the start is the usual arrangement, so the
    /// arrival time starts an hour and a half ahead of the ceremony.
    static func suggestedArrival(from startTime: Date) -> Date {
        Calendar.current.date(byAdding: .minute, value: -90, to: startTime) ?? startTime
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
                Section("Venue & arrival") {
                    TextField("Full address", text: $venueAddress, axis: .vertical)
                        .lineLimit(2...4)
                    Toggle("Arrival time", isOn: $hasArrivalTime.animation())
                    if hasArrivalTime {
                        DatePicker("Arrive by",
                                   selection: $arrivalTime,
                                   displayedComponents: .hourAndMinute)
                    }
                    TextField("Planner name", text: $plannerName)
                        .textContentType(.name)
                    TextField("Planner phone", text: $plannerPhone)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)
                    TextField("Access notes — parking, gate code, which door",
                              text: $accessNotes,
                              axis: .vertical)
                        .lineLimit(2...4)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ivory)
            .navigationTitle("Edit details")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        var updated = ceremony
                        updated.coupleNames = coupleNames.trimmingCharacters(in: .whitespaces)
                        updated.venue = venue.trimmingCharacters(in: .whitespaces)
                        updated.date = date
                        updated.startTime = startTime
                        updated.venueAddress = venueAddress
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                        updated.arrivalTime = hasArrivalTime ? arrivalTime : nil
                        updated.plannerName = plannerName
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                        updated.plannerPhone = plannerPhone
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                        updated.accessNotes = accessNotes
                            .trimmingCharacters(in: .whitespacesAndNewlines)
                        onSave(updated)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(coupleNames.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .tint(Theme.gold)
    }
}