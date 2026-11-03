//
//  CeremoniesHomeView.swift
//  Untitled20
//

import SwiftUI

struct CeremoniesHomeView: View {
    @EnvironmentObject private var store: CeremonyStore
    @State private var searchText = ""
    @State private var path = [UUID]()
    @State private var showingNew = false

    private var filtered: [Ceremony] {
        let sorted = store.sortedForDisplay()
        guard !searchText.isEmpty else { return sorted }
        return sorted.filter {
            $0.coupleNames.localizedCaseInsensitiveContains(searchText)
                || $0.venue.localizedCaseInsensitiveContains(searchText)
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
                } else if filtered.isEmpty {
                    ContentUnavailableView.search(text: searchText)
                } else {
                    ceremonyList
                }
            }
            .navigationTitle("AisleCue")
            .searchable(text: $searchText,
                        placement: .navigationBarDrawer(displayMode: .always),
                        prompt: "Search ceremonies")
            .navigationDestination(for: UUID.self) { id in
                CeremonyEditorView(ceremonyID: id)
            }
            .safeAreaInset(edge: .bottom) { newCeremonyButton }
            .sheet(isPresented: $showingNew) {
                NewCeremonyView { ceremony in
                    store.add(ceremony)
                    path.append(ceremony.id)
                }
            }
        }
        .tint(Theme.gold)
    }

    private var ceremonyList: some View {
        List {
            ForEach(filtered) { ceremony in
                Button {
                    path.append(ceremony.id)
                } label: {
                    CeremonyCardView(ceremony: ceremony)
                }
                .buttonStyle(.plain)
                .listRowBackground(Color.clear)
                .listRowSeparator(.hidden)
                .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                    Button(role: .destructive) {
                        withAnimation { store.delete(ceremony) }
                    } label: {
                        Label("Delete", systemImage: "trash")
                    }
                }
            }
        }
        .listStyle(.plain)
        .scrollContentBackground(.hidden)
        .scrollDismissesKeyboard(.interactively)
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

    var body: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(Theme.gold)
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 7) {
                Text(ceremony.displayTitle)
                    .font(Theme.serif(.title3, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)

                Text(ceremony.metadataLine)
                    .font(.subheadline)
                    .foregroundStyle(Theme.inkSoft)
                    .lineLimit(1)

                Text(ceremony.cueCountText)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(Theme.gold)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Theme.goldSoft, in: Capsule())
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
    var onCreate: (Ceremony) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var coupleNames = ""
    @State private var venue = ""
    @State private var date = Calendar.current.date(byAdding: .day, value: 14, to: Date()) ?? Date()
    @State private var startTime = Ceremony.defaultStartTime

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
                        onCreate(Ceremony(
                            coupleNames: coupleNames.trimmingCharacters(in: .whitespaces),
                            venue: venue.trimmingCharacters(in: .whitespaces),
                            date: date,
                            startTime: startTime
                        ))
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

// MARK: - Edit ceremony details sheet

struct CeremonyDetailSheet: View {
    let ceremony: Ceremony
    var onSave: (Ceremony) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var coupleNames = ""
    @State private var venue = ""
    @State private var date = Date()
    @State private var startTime = Date()

    init(ceremony: Ceremony, onSave: @escaping (Ceremony) -> Void) {
        self.ceremony = ceremony
        self.onSave = onSave
        _coupleNames = State(initialValue: ceremony.coupleNames)
        _venue = State(initialValue: ceremony.venue)
        _date = State(initialValue: ceremony.date)
        _startTime = State(initialValue: ceremony.startTime)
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