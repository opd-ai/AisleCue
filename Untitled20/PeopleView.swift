//
//  PeopleView.swift
//  Untitled20
//

import SwiftUI

// MARK: - Route

/// The people screen of one ceremony, opened from that ceremony's menu.
struct CeremonyPeopleRoute: Hashable {
    let ceremonyID: UUID
}

// MARK: - People screen

/// Everyone with a part in the ceremony beyond the couple: readers, witnesses,
/// musicians and the planner, each with a role and a note for the day.
struct PeopleView: View {
    let ceremonyID: UUID

    @EnvironmentObject private var store: CeremonyStore
    @Environment(\.openURL) private var openURL
    @State private var personSheet: PersonSheetItem?

    private var ceremony: Ceremony {
        store.ceremonies.first(where: { $0.id == ceremonyID }) ?? Ceremony()
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                header

                if ceremony.people.isEmpty {
                    emptyCard
                } else {
                    ForEach(ceremony.people) { person in
                        personCard(person)
                    }
                }

                addButton
                    .padding(.top, 2)
            }
            .padding(.horizontal, 16)
            .padding(.top, 6)
            .padding(.bottom, 28)
        }
        .scrollDismissesKeyboard(.interactively)
        .background(Theme.ivory)
        .navigationTitle("People")
        .navigationBarTitleDisplayMode(.inline)
        .sheet(item: $personSheet) { item in
            PersonEditSheet(person: item.person, onSave: save, onDelete: delete)
                .tint(Theme.gold)
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                Text(ceremony.displayTitle)
                    .font(Theme.serif(.title2, weight: .semibold))
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)

                Spacer(minLength: 8)

                if !ceremony.people.isEmpty {
                    Text(peopleCountText)
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.gold)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Theme.goldSoft, in: Capsule())
                }
            }

            Text("Readers, witnesses, musicians and the planner — everyone the ceremony relies on.")
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.top, 4)
        .padding(.bottom, 2)
    }

    private var peopleCountText: String {
        ceremony.people.count == 1 ? "1 person" : "\(ceremony.people.count) people"
    }

    // MARK: - Person card

    private func personCard(_ person: CeremonyPerson) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                personSheet = PersonSheetItem(person: person)
            } label: {
                HStack(alignment: .top, spacing: 12) {
                    monogram(person)

                    VStack(alignment: .leading, spacing: 7) {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text(person.displayName)
                                .font(Theme.serif(.headline, weight: .semibold))
                                .foregroundStyle(Theme.ink)
                                .lineLimit(1)

                            if person.hasContactDetails {
                                Image(systemName: "phone.fill")
                                    .font(.system(size: 9, weight: .semibold))
                                    .foregroundStyle(Theme.gold)
                                    .accessibilityHidden(true)
                            }

                            Spacer(minLength: 6)

                            if !person.role.trimmingCharacters(in: .whitespaces).isEmpty {
                                Text(person.role.uppercased())
                                    .font(.caption2.weight(.bold))
                                    .tracking(0.6)
                                    .foregroundStyle(Theme.gold)
                                    .lineLimit(1)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 3)
                                    .background(Theme.goldSoft, in: Capsule())
                            }
                        }

                        if !person.note.trimmingCharacters(in: .whitespaces).isEmpty {
                            HStack(alignment: .firstTextBaseline, spacing: 6) {
                                Image(systemName: "text.bubble")
                                    .font(.caption2)
                                Text(person.note)
                                    .font(.subheadline)
                                    .lineLimit(3)
                            }
                            .foregroundStyle(Theme.inkSoft)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if person.hasContactDetails && hasActionableContact(person) {
                contactRow(person)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
        .contextMenu {
            Button {
                personSheet = PersonSheetItem(person: person)
            } label: {
                Label("Edit person", systemImage: "square.and.pencil")
            }
            Button(role: .destructive) {
                delete(person)
            } label: {
                Label("Delete person", systemImage: "trash")
            }
        }
    }

    private func monogram(_ person: CeremonyPerson) -> some View {
        Text(person.initials.isEmpty ? "?" : person.initials)
            .font(Theme.serif(.subheadline, weight: .semibold))
            .foregroundStyle(Theme.gold)
            .frame(width: 38, height: 38)
            .background(Circle().fill(Theme.goldSoft))
            .overlay(Circle().strokeBorder(Theme.gold.opacity(0.45), lineWidth: 1))
            .padding(.top, 1)
    }

    // MARK: - Contact buttons

    /// Call, message and email straight from the card, so the officiant isn't
    /// copying a number across to another app in the middle of the day.
    private func contactRow(_ person: CeremonyPerson) -> some View {
        HStack(spacing: 8) {
            if let number = dialableNumber(person) {
                contactChip("Call", systemImage: "phone.fill",
                            label: "Call \(person.displayName) on \(person.trimmedPhone)") {
                    open(URL(string: "tel://\(number)"))
                }

                contactChip("Message", systemImage: "message.fill",
                            label: "Message \(person.displayName) on \(person.trimmedPhone)") {
                    open(URL(string: "sms:\(number)"))
                }
            }

            if let mail = mailURL(person) {
                contactChip("Email", systemImage: "envelope.fill",
                            label: "Email \(person.displayName) at \(person.trimmedEmail)") {
                    open(mail)
                }
            }

            Spacer(minLength: 0)
        }
        .padding(.leading, 50)
    }

    private func contactChip(_ title: String,
                             systemImage: String,
                             label: String,
                             action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Image(systemName: systemImage)
                    .font(.system(size: 10, weight: .semibold))
                Text(title)
                    .font(.caption.weight(.semibold))
            }
            .foregroundStyle(Theme.gold)
            .padding(.horizontal, 11)
            .padding(.vertical, 6)
            .background(Theme.goldSoft, in: Capsule())
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }

    /// The digits a phone link needs; nil when the field holds no number.
    private func dialableNumber(_ person: CeremonyPerson) -> String? {
        let digits = person.trimmedPhone.filter { $0.isNumber || $0 == "+" }
        return digits.isEmpty ? nil : digits
    }

    /// Whether the card has a link worth showing: a number to dial or an
    /// address to write to.
    private func hasActionableContact(_ person: CeremonyPerson) -> Bool {
        dialableNumber(person) != nil || mailURL(person) != nil
    }

    private func mailURL(_ person: CeremonyPerson) -> URL? {
        let address = person.trimmedEmail
        guard !address.isEmpty else { return nil }
        return URL(string: "mailto:\(address)")
    }

    private func open(_ url: URL?) {
        guard let url else { return }
        openURL(url)
    }

    // MARK: - Empty state & add

    private var emptyCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("No one listed yet")
                .font(Theme.serif(.headline, weight: .semibold))
                .foregroundStyle(Theme.ink)

            Text("Add readers, witnesses, musicians and the planner, each with a note — what they read, how to say their name, whether they need the mic.")
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }

    private var addButton: some View {
        Button {
            personSheet = PersonSheetItem(person: nil)
        } label: {
            Label("Add person", systemImage: "plus")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.gold)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 13)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .strokeBorder(Theme.gold.opacity(0.5),
                                      style: StrokeStyle(lineWidth: 1.4, dash: [5, 4]))
                )
        }
        .buttonStyle(.plain)
    }

    // MARK: - Actions

    private func save(_ person: CeremonyPerson) {
        var updated = person
        updated.name = person.name.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.role = person.role.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.note = person.note.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.phone = person.phone.trimmingCharacters(in: .whitespacesAndNewlines)
        updated.email = person.email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !updated.name.isEmpty else { return }

        store.mutate(ceremonyID) { ceremony in
            if let index = ceremony.people.firstIndex(where: { $0.id == updated.id }) {
                ceremony.people[index] = updated
            } else {
                ceremony.people.append(updated)
            }
        }
    }

    private func delete(_ person: CeremonyPerson) {
        store.mutate(ceremonyID) { $0.people.removeAll { $0.id == person.id } }
    }
}

// MARK: - Sheet presentation

private struct PersonSheetItem: Identifiable {
    let id = UUID()
    /// Nil when a new person is being added.
    let person: CeremonyPerson?
}

// MARK: - Add / edit sheet

struct PersonEditSheet: View {
    let person: CeremonyPerson?
    var onSave: (CeremonyPerson) -> Void
    var onDelete: (CeremonyPerson) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var personID: UUID
    @State private var name: String
    @State private var role: String
    @State private var note: String
    @State private var phone: String
    @State private var email: String

    init(person: CeremonyPerson?,
         onSave: @escaping (CeremonyPerson) -> Void,
         onDelete: @escaping (CeremonyPerson) -> Void) {
        self.person = person
        self.onSave = onSave
        self.onDelete = onDelete
        let start = person ?? CeremonyPerson(name: "")
        _personID = State(initialValue: start.id)
        _name = State(initialValue: start.name)
        _role = State(initialValue: start.role)
        _note = State(initialValue: start.note)
        _phone = State(initialValue: start.phone)
        _email = State(initialValue: start.email)
    }

    private var isNew: Bool { person == nil }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Person") {
                    TextField("Full name (e.g. Saoirse Doyle)", text: $name)
                        .font(Theme.serif(.body))
                    TextField("Role (e.g. Reader, Witness, Musician, Planner)", text: $role)
                }

                Section {
                    TextField("What they read, how to say their name, mic needs",
                              text: $note,
                              axis: .vertical)
                        .lineLimit(2...5)
                } header: {
                    Text("Note")
                } footer: {
                    Text("Keep it short — “Reads the second reading”, “SUR-sha”, “Needs a handheld mic”.")
                }

                Section {
                    TextField("Phone number", text: $phone)
                        .keyboardType(.phonePad)
                        .textContentType(.telephoneNumber)
                    TextField("Email address", text: $email)
                        .keyboardType(.emailAddress)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .textContentType(.emailAddress)
                } header: {
                    Text("Contact")
                } footer: {
                    Text("Optional. A number adds call and message buttons to their card; an address adds an email button.")
                }

                if !isNew {
                    Section {
                        Button(role: .destructive) {
                            if let person { onDelete(person) }
                            dismiss()
                        } label: {
                            Label("Delete person", systemImage: "trash")
                        }
                    }
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ivory)
            .navigationTitle(isNew ? "Add person" : "Edit person")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(CeremonyPerson(id: personID,
                                              name: name,
                                              role: role,
                                              note: note,
                                              phone: phone,
                                              email: email))
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(trimmedName.isEmpty)
                }
            }
        }
    }
}
