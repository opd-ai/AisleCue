//
//  CeremonyTemplates.swift
//  Untitled20
//

import SwiftUI

// MARK: - Template model

/// A reusable ceremony skeleton: the usual sections in order, with placeholder
/// wording the officiant rewrites for each couple.
struct CeremonyTemplate: Identifiable, Codable, Equatable {
    var id = UUID()
    var name: String
    var summary: String
    var cues: [CueCard]
    var isBuiltIn: Bool = false
    var createdAt: Date = Date()

    var cueCountText: String {
        cues.count == 1 ? "1 cue" : "\(cues.count) cues"
    }

    var sectionListText: String {
        cues.map(\.title).joined(separator: " · ")
    }

    /// Fresh cards, so a cue book built from a template never shares cue ids with it.
    func freshCues() -> [CueCard] {
        cues.map {
            CueCard(title: $0.title, script: $0.script, nameNote: $0.nameNote, reminder: $0.reminder)
        }
    }

    /// A skeleton taken from a ceremony the officiant has already written.
    /// Phonetic name notes are left behind: they belong to one couple's names.
    static func custom(name: String, from ceremony: Ceremony, createdAt: Date = Date()) -> CeremonyTemplate {
        CeremonyTemplate(
            name: name,
            summary: ceremony.coupleNames.isEmpty
                ? "Saved from your cue book"
                : "Saved from \(ceremony.coupleNames)",
            cues: ceremony.cues.map {
                CueCard(title: $0.title, script: $0.script, reminder: $0.reminder)
            },
            isBuiltIn: false,
            createdAt: createdAt
        )
    }
}

// MARK: - Built-in library

extension CeremonyTemplate {
    /// The skeletons every officiant starts with. Their ids are fixed so a
    /// selection survives the view rebuilding.
    static var builtIns: [CeremonyTemplate] { [classic, civil, elopement] }

    static let classic = CeremonyTemplate(
        id: UUID(uuidString: "7A0C9C11-0A4E-4A2E-9E45-1C0A1E51A001")!,
        name: "Classic",
        summary: "The full traditional arc — processional, readings, vows, rings and a unity ritual.",
        cues: [
            CueCard(
                title: "Processional",
                script: """
                [Music begins. Ask guests to stand as the couple walks in, then invite them to be seated.]

                Good afternoon, everyone. Please be seated.
                """,
                reminder: "Confirm the aisle is clear and the music cue is set"
            ),
            CueCard(
                title: "Welcome",
                script: """
                Welcome, family and friends. We are gathered here today, in the presence of the people who love them most, to celebrate the marriage of [Partner One] and [Partner Two].

                [Venue] has given us this hour; let us give them our full attention.
                """
            ),
            CueCard(
                title: "Declaration of Intent",
                script: """
                [The couple faces one another. Keep the microphone between you and them.]

                [Name], do you take [Name] to be your wedded spouse, to share your life and your love from this day forward?

                [Repeat for the second partner. Wait for a clear answer each time.]
                """
            ),
            CueCard(
                title: "Reading",
                script: """
                [Reader's name] will now read for us.

                [Introduce the reader in one line: their name, and what the reading means to the couple.]

                [Pause while they come forward and find their place.]
                """,
                reminder: "Hand the mic to the reader and step back"
            ),
            CueCard(
                title: "Charge to the Couple",
                script: """
                [Name] and [Name], marriage is a promise made in front of witnesses and kept on ordinary mornings.

                Say what you mean today, and mean what you say every day after.
                """
            ),
            CueCard(
                title: "Vows",
                script: """
                Please turn to one another and take each other's hands.

                [The couple reads or repeats their vows. Pause after each one and let the silence hold.]

                These are the promises you will keep for the rest of your lives. Speak them slowly.
                """,
                reminder: "Vow cards in hand, rings out of the box"
            ),
            CueCard(
                title: "Ring Exchange",
                script: """
                May these rings be a sign of the promise you have made today: worn as a reminder of it, and returned to again and again.

                [Name], place the ring on [Name]'s finger and repeat after me: with this ring, I marry you.
                """,
                reminder: "Check the ring size — swap hands if it sticks"
            ),
            CueCard(
                title: "Unity Ritual",
                script: """
                [Choose one ritual — candle, sand or handfasting — and confirm the props are on the table before you begin.]

                Two lives, two families, brought together into one.
                """,
                reminder: "Props on the table, lighter tested — skip if the couple opted out"
            ),
            CueCard(
                title: "Pronouncement",
                script: """
                By the authority given to me, and in the presence of these witnesses, I now pronounce you married.

                [Name] and [Name], you are married.
                """,
                reminder: "Licence signed and witnessed before you say this"
            ),
            CueCard(
                title: "The Kiss",
                script: """
                You may kiss each other.

                [Cue the applause; pause and let it land before you move on.]
                """
            ),
            CueCard(
                title: "Recessional",
                script: """
                It is my great joy to present [Couple] for the first time as a married couple.

                [Music up. Step to the side and let them lead the way out.]
                """,
                reminder: "Point the couple to the exit, then follow two paces behind"
            )
        ]
    )

    static let civil = CeremonyTemplate(
        id: UUID(uuidString: "7A0C9C11-0A4E-4A2E-9E45-1C0A1E51A002")!,
        name: "Civil",
        summary: "A short registry-room ceremony: the legal declarations, statutory vows and the signing.",
        cues: [
            CueCard(
                title: "Processional",
                script: """
                [Guests are seated. The couple comes in together and stands before you. No music required — a registry room is quiet by design.]
                """,
                reminder: "ID and licence on the table in front of you"
            ),
            CueCard(
                title: "Opening & Legal Statement",
                script: """
                We are here today to witness and to celebrate the marriage of [Partner One] and [Partner Two].

                I am [Officiant], appointed to solemnise this marriage.
                """,
                reminder: "Say the legal wording exactly as your jurisdiction requires"
            ),
            CueCard(
                title: "Declaration of No Impediment",
                script: """
                Before we continue: if anyone present knows of any lawful reason why [Name] and [Name] may not be married, they should speak now or hold their peace.

                [Pause. Count three seconds — the pause is part of the ceremony.]
                """
            ),
            CueCard(
                title: "Declaration of Intent",
                script: """
                [Name], do you take [Name] to be your wedded spouse?

                [Both partners answer in turn. Repeat for the second name.]
                """,
                reminder: "Hold the mic so the witnesses hear both answers"
            ),
            CueCard(
                title: "Vows",
                script: """
                Please repeat after me.

                I, [Name], take you, [Name], to be my wedded spouse, to have and to hold from this day forward.

                [One partner at a time. Keep each phrase short enough to repeat comfortably.]
                """
            ),
            CueCard(
                title: "Ring Exchange",
                script: """
                [Rings are optional in a civil ceremony — confirm with the couple before the day.]

                May these rings be a sign of the promises you have made today.
                """,
                reminder: "Rings out of the box and on the table, not in a pocket"
            ),
            CueCard(
                title: "Signing of the Register",
                script: """
                [The couple and both witnesses sign now. Hand over the pen, point to the correct lines, and check the date twice.]

                While they sign: a word to the guests, or quiet music.
                """,
                reminder: "Pen, register and two witnesses ready before you announce anything"
            ),
            CueCard(
                title: "Pronouncement",
                script: """
                It is my privilege to declare you married.

                [Name] and [Name], congratulations.
                """
            ),
            CueCard(
                title: "Recessional",
                script: """
                Please stand for the recessional.

                [Direct the couple to the door and the guests to the exit. The photographs usually start here.]
                """
            )
        ]
    )

    static let elopement = CeremonyTemplate(
        id: UUID(uuidString: "7A0C9C11-0A4E-4A2E-9E45-1C0A1E51A003")!,
        name: "Intimate elopement",
        summary: "Seven quiet cues for a small room — no processional, no microphone, long pauses.",
        cues: [
            CueCard(
                title: "Arrival & Welcome",
                script: """
                [No processional and no music. Greet the couple and their witnesses, then bring the small group into a circle.]

                We are gathered here together — no aisle, no crowd, just the people who needed to be here.
                """
            ),
            CueCard(
                title: "Words for the Two of Them",
                script: """
                [Speak directly and without a microphone. A quiet room needs no volume, only pauses.]

                [Name] and [Name], you chose the smallest possible ceremony, which means every word in it can be meant.

                [Say two sentences about how they met or why they are here. Nothing longer — small rooms make long speeches heavy.]
                """
            ),
            CueCard(
                title: "Vows",
                script: """
                Turn to one another and say the promises you wrote.

                [Pause after each vow. In a small room the silence carries further than volume does.]
                """,
                reminder: "Vow cards, if they wrote them down"
            ),
            CueCard(
                title: "Ring Exchange",
                script: """
                [One ring or two, passed between the two of them rather than handed over by you.]

                With this ring, I marry you.
                """
            ),
            CueCard(
                title: "Pronouncement",
                script: """
                By the authority vested in me, I pronounce you married.

                [Let the room hold it for a beat before you speak again.]
                """
            ),
            CueCard(
                title: "Signing the Licence",
                script: """
                [Sign at the table with both witnesses. Hand over the pen, point to the correct lines, check the date twice.]
                """,
                reminder: "Pen, licence and two witnesses ready before you begin"
            ),
            CueCard(
                title: "A Quiet Close",
                script: """
                That is the whole ceremony — congratulations.

                [Point them to the door, or to the photographer. Then step away and let them have the day.]
                """
            )
        ]
    )
}

// MARK: - Template card

/// One starting point in the "Start from" strip on the new-ceremony sheet.
struct TemplateChoiceCard: View {
    let name: String
    let summary: String
    let sectionList: String
    let badge: String
    let icon: String
    let isSelected: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 7) {
            HStack(alignment: .top) {
                Image(systemName: icon)
                    .font(.caption)
                    .foregroundStyle(isSelected ? Theme.gold : Theme.inkSoft)

                Spacer(minLength: 6)

                Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                    .font(.footnote)
                    .foregroundStyle(isSelected ? Theme.gold : Theme.ink.opacity(0.15))
            }

            Text(name)
                .font(Theme.serif(.headline))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)
                .minimumScaleFactor(0.85)

            Text(summary)
                .font(.caption)
                .foregroundStyle(Theme.inkSoft)
                .lineLimit(2)
                .fixedSize(horizontal: false, vertical: true)

            Spacer(minLength: 0)

            if !sectionList.isEmpty {
                Text(sectionList)
                    .font(.caption2)
                    .foregroundStyle(Theme.ink.opacity(0.4))
                    .lineLimit(2)
            }

            Text(badge)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(isSelected ? Theme.gold : Theme.inkSoft)
                .lineLimit(1)
                .padding(.horizontal, 8)
                .padding(.vertical, 3)
                .background(isSelected ? Theme.goldSoft : Theme.ink.opacity(0.05), in: Capsule())
        }
        .padding(12)
        .frame(width: 176, height: 198, alignment: .topLeading)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(isSelected ? Theme.gold : Theme.ink.opacity(0.08),
                              lineWidth: isSelected ? 1.8 : 1)
        )
        .shadow(color: .black.opacity(isSelected ? 0.08 : 0.03),
                radius: isSelected ? 8 : 4, y: 2)
    }
}

// MARK: - Save as template sheet

struct SaveTemplateSheet: View {
    let ceremony: Ceremony
    var onSave: (CeremonyTemplate) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name: String

    init(ceremony: Ceremony, onSave: @escaping (CeremonyTemplate) -> Void) {
        self.ceremony = ceremony
        self.onSave = onSave
        _name = State(initialValue: ceremony.coupleNames.isEmpty ? "My ceremony" : ceremony.coupleNames)
    }

    private var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        NavigationStack {
            Form {
                Section("Template name") {
                    TextField("e.g. Garden ceremony", text: $name)
                        .font(Theme.serif(.body))
                }

                Section {
                    ForEach(Array(ceremony.cues.enumerated()), id: \.element.id) { index, cue in
                        HStack(spacing: 10) {
                            Text("\(index + 1)")
                                .font(.caption2.weight(.bold))
                                .foregroundStyle(Theme.gold)
                                .frame(width: 16, alignment: .leading)

                            Text(cue.title.isEmpty ? "Untitled cue" : cue.title)
                                .font(.subheadline)
                                .foregroundStyle(Theme.ink)
                                .lineLimit(1)
                        }
                    }
                } header: {
                    Text("Sections · \(ceremony.cues.count)")
                } footer: {
                    Text("Everything above is copied as a starting point for future ceremonies. Phonetic name notes stay behind — they belong to this couple.")
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ivory)
            .navigationTitle("Save as template")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(CeremonyTemplate.custom(name: trimmedName, from: ceremony))
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(trimmedName.isEmpty || ceremony.cues.isEmpty)
                }
            }
        }
    }
}
