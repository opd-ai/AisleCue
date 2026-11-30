//
//  Models.swift
//  Untitled20
//

import Foundation
import SwiftUI

// MARK: - Cue card

struct CueCard: Identifiable, Codable, Equatable, Hashable {
    var id = UUID()
    var title: String
    var script: String
    var nameNote: String = ""
    var reminder: String = ""
    /// The officiant's own guess at how long this cue runs, in seconds. `nil`
    /// leaves it to the rehearsal timing, or the length the app suggests from
    /// the script.
    var estimatedDuration: TimeInterval? = nil
}

// MARK: - Person

/// Someone with a part in the ceremony besides the couple: a reader, a witness,
/// a musician, the planner.
struct CeremonyPerson: Identifiable, Codable, Equatable, Hashable {
    var id = UUID()
    var name: String
    var role: String = ""
    /// What they read, how their name is pronounced, whether they need the mic.
    var note: String = ""
    /// How to reach them on the day. Both optional — a card without either is
    /// simply a name, a role and a note.
    var phone: String = ""
    var email: String = ""

    var displayName: String {
        name.isEmpty ? "Unnamed person" : name
    }

    /// The two letters on the card's monogram.
    var initials: String {
        let words = name
            .split(separator: " ")
            .filter { $0.first?.isLetter == true }
        return String(words.prefix(2).compactMap(\.first)).uppercased()
    }

    var trimmedPhone: String {
        phone.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var trimmedEmail: String {
        email.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Whether the card offers any way to reach them: a number to call and
    /// message, an address to write to, or both.
    var hasContactDetails: Bool {
        !trimmedPhone.isEmpty || !trimmedEmail.isEmpty
    }

    enum CodingKeys: String, CodingKey {
        case id, name, role, note, phone, email
    }

    init(id: UUID = UUID(),
         name: String,
         role: String = "",
         note: String = "",
         phone: String = "",
         email: String = "") {
        self.id = id
        self.name = name
        self.role = role
        self.note = note
        self.phone = phone
        self.email = email
    }

    /// People saved before their contact details existed simply have none.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        role = try container.decodeIfPresent(String.self, forKey: .role) ?? ""
        note = try container.decodeIfPresent(String.self, forKey: .note) ?? ""
        phone = try container.decodeIfPresent(String.self, forKey: .phone) ?? ""
        email = try container.decodeIfPresent(String.self, forKey: .email) ?? ""
    }
}

// MARK: - Day-of checklist

/// Something that has to be in hand on the day, and whether it is ready.
struct ChecklistItem: Identifiable, Codable, Equatable, Hashable {
    var id = UUID()
    var title: String
    var isReady: Bool = false

    /// The list a ceremony starts from: the things most officiants cannot leave
    /// the house without. Fresh items each time, so their ids never repeat.
    static var defaults: [ChecklistItem] {
        [
            ChecklistItem(title: "Marriage licence"),
            ChecklistItem(title: "Rings"),
            ChecklistItem(title: "Vow cards"),
            ChecklistItem(title: "Mic batteries"),
            ChecklistItem(title: "Water"),
            ChecklistItem(title: "Reader's copy")
        ]
    }
}

// MARK: - Paperwork photo

struct PaperworkPhoto: Identifiable, Codable, Equatable {
    var id: UUID
    var title: String
    var fileName: String
    var addedAt: Date

    init(id: UUID = UUID(), title: String, fileName: String, addedAt: Date = Date()) {
        self.id = id
        self.title = title
        self.fileName = fileName
        self.addedAt = addedAt
    }

    var dateText: String {
        addedAt.formatted(.dateTime.day().month(.abbreviated).locale(Locale(identifier: "en_GB")))
    }
}

// MARK: - Saved reading

/// A passage the officiant keeps across weddings: a reading, a poem, a blessing.
/// Saved from a cue's script, it can be dropped into any later cue book.
struct SavedReading: Identifiable, Codable, Equatable, Hashable {
    var id = UUID()
    var title: String
    /// The line under the title on the card — "Sonnet 116 · Shakespeare",
    /// "Reading · Traditional".
    var source: String
    var script: String
    var savedAt: Date = Date()

    init(id: UUID = UUID(),
         title: String,
         source: String = "",
         script: String,
         savedAt: Date = Date()) {
        self.id = id
        self.title = title
        self.source = source
        self.script = script
        self.savedAt = savedAt
    }

    var displayTitle: String {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Untitled passage" : trimmed
    }

    /// The source line as the card shows it: small caps in gold.
    var uppercasedSource: String {
        let trimmed = source.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? "Passage" : trimmed.uppercased()
    }

    var trimmedScript: String {
        script.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// The passage flattened onto one run of text, for the card's two-line
    /// excerpt.
    var excerpt: String {
        trimmedScript
            .components(separatedBy: .newlines)
            .map { $0.trimmingCharacters(in: .whitespaces) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
    }

    /// The words with their line breaks flattened and their case lowered, so a
    /// passage copied into a cue still reads as the same passage.
    static func normalised(_ text: String) -> String {
        text.split(whereSeparator: \.isWhitespace)
            .joined(separator: " ")
            .lowercased()
    }
}

// MARK: - Ceremony

struct Ceremony: Identifiable, Codable, Equatable {
    var id = UUID()
    var coupleNames: String
    var venue: String
    /// The venue's full address — street, town, postcode — for the day itself.
    var venueAddress: String = ""
    /// The clock time the officiant should be on site. `nil` until they set one.
    var arrivalTime: Date? = nil
    /// Who to ask for on the day, and the number that reaches them.
    var plannerName: String = ""
    var plannerPhone: String = ""
    /// Parking, a gate code, which door to use: the line the officiant needs
    /// when they arrive.
    var accessNotes: String = ""
    /// The couple's requests and anything the officiant should handle with care.
    var coupleNotes: String = ""
    /// What happened afterwards: follow-ups, how it went, what to remember for
    /// the next ceremony. Deliberately kept apart from `coupleNotes`, which is
    /// about what was asked for beforehand.
    var postCeremonyNotes: String = ""
    var date: Date
    var startTime: Date
    var cues: [CueCard]
    /// Everyone in the ceremony beyond the couple, in the order they were added.
    var people: [CeremonyPerson] = []
    /// Photograph files kept in this ceremony's private on-device folder.
    var paperworkPhotos: [PaperworkPhoto] = []
    /// The day-of checklist, pre-filled with the usual kit and ticked off as it's gathered.
    var checklist: [ChecklistItem] = ChecklistItem.defaults
    /// Timings from the most recent rehearsal, if the officiant has timed one.
    var rehearsal: RehearsalResult?
    /// Whether the evening-before and before-start reminders are booked.
    var remindersEnabled: Bool = false
    /// Whether the independent arrival-time reminder is booked.
    var arrivalReminderEnabled: Bool = false
    /// The local hour for the evening-before reminder (24-hour clock).
    var eveningReminderHour: Int = 19
    /// How many minutes before the start the second reminder arrives.
    var startReminderLeadMinutes: Int = 60
    /// Set when the officiant moves a ceremony whose day has passed back into
    /// the home screen's upcoming list.
    var pinnedToUpcoming: Bool = false

    init(id: UUID = UUID(),
         coupleNames: String = "",
         venue: String = "",
         date: Date = Date(),
         startTime: Date = Ceremony.defaultStartTime,
         cues: [CueCard] = [],
         people: [CeremonyPerson] = []) {
        self.id = id
        self.coupleNames = coupleNames
        self.venue = venue
        self.date = date
        self.startTime = startTime
        self.cues = cues
        self.people = people
    }

    enum CodingKeys: String, CodingKey {
        case id, coupleNames, venue, venueAddress, arrivalTime, plannerName, plannerPhone,
             accessNotes, coupleNotes, postCeremonyNotes, date, startTime, cues, people,
             paperworkPhotos, checklist, rehearsal, pinnedToUpcoming,
             remindersEnabled, arrivalReminderEnabled, eveningReminderHour, startReminderLeadMinutes
    }

    /// Cue books saved before the people list, the checklist or the day's
    /// logistics existed simply have none — and the checklist starts from the
    /// usual kit.
    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(UUID.self, forKey: .id)
        coupleNames = try container.decode(String.self, forKey: .coupleNames)
        venue = try container.decode(String.self, forKey: .venue)
        venueAddress = try container.decodeIfPresent(String.self, forKey: .venueAddress) ?? ""
        arrivalTime = try container.decodeIfPresent(Date.self, forKey: .arrivalTime)
        plannerName = try container.decodeIfPresent(String.self, forKey: .plannerName) ?? ""
        plannerPhone = try container.decodeIfPresent(String.self, forKey: .plannerPhone) ?? ""
        accessNotes = try container.decodeIfPresent(String.self, forKey: .accessNotes) ?? ""
        coupleNotes = try container.decodeIfPresent(String.self, forKey: .coupleNotes) ?? ""
        postCeremonyNotes = try container.decodeIfPresent(String.self, forKey: .postCeremonyNotes) ?? ""
        date = try container.decode(Date.self, forKey: .date)
        startTime = try container.decode(Date.self, forKey: .startTime)
        cues = try container.decode([CueCard].self, forKey: .cues)
        people = try container.decodeIfPresent([CeremonyPerson].self, forKey: .people) ?? []
        paperworkPhotos = try container.decodeIfPresent([PaperworkPhoto].self, forKey: .paperworkPhotos) ?? []
        checklist = try container.decodeIfPresent([ChecklistItem].self, forKey: .checklist)
            ?? ChecklistItem.defaults
        rehearsal = try container.decodeIfPresent(RehearsalResult.self, forKey: .rehearsal)
        pinnedToUpcoming = try container.decodeIfPresent(Bool.self, forKey: .pinnedToUpcoming)
            ?? false
        remindersEnabled = try container.decodeIfPresent(Bool.self, forKey: .remindersEnabled)
            ?? false
        arrivalReminderEnabled = try container.decodeIfPresent(Bool.self, forKey: .arrivalReminderEnabled)
            ?? false
        eveningReminderHour = try container.decodeIfPresent(Int.self, forKey: .eveningReminderHour)
            ?? 19
        startReminderLeadMinutes = try container.decodeIfPresent(Int.self, forKey: .startReminderLeadMinutes)
            ?? 60
    }

    static var defaultStartTime: Date {
        Calendar.current.date(bySettingHour: 16, minute: 0, second: 0, of: Date()) ?? Date()
    }

    var scheduledStart: Date {
        let calendar = Calendar.current
        var components = calendar.dateComponents([.year, .month, .day], from: date)
        let timeComponents = calendar.dateComponents([.hour, .minute], from: startTime)
        components.hour = timeComponents.hour
        components.minute = timeComponents.minute
        return calendar.date(from: components) ?? date
    }

    /// Whether the ceremony's day has already gone by.
    var isPast: Bool {
        scheduledStart < Calendar.current.startOfDay(for: Date())
    }

    /// Whether the ceremony belongs at the top of the home screen: its day is
    /// still ahead, or the officiant moved it back up out of the archive.
    var showsUpcoming: Bool {
        pinnedToUpcoming || !isPast
    }

    var displayTitle: String {
        coupleNames.isEmpty ? "Untitled ceremony" : coupleNames
    }

    var dateText: String {
        date.formatted(.dateTime.weekday(.abbreviated).month(.abbreviated).day())
    }

    var timeText: String {
        startTime.formatted(.dateTime.hour().minute())
    }

    var metadataLine: String {
        [dateText, venue.trimmingCharacters(in: .whitespaces), timeText]
            .filter { !$0.isEmpty }
            .joined(separator: " · ")
    }

    var cueCountText: String {
        if cues.isEmpty { return "Draft" }
        return cues.count == 1 ? "1 cue" : "\(cues.count) cues"
    }

    // MARK: - The day's logistics

    var trimmedVenueAddress: String {
        venueAddress.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var trimmedPlannerName: String {
        plannerName.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var trimmedPlannerPhone: String {
        plannerPhone.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var trimmedAccessNotes: String {
        accessNotes.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    /// Whether the "On the day" card has anything to show: a full address, an
    /// arrival time or a planner to reach.
    var showsDayLogistics: Bool {
        !trimmedVenueAddress.isEmpty
            || arrivalTime != nil
            || !trimmedPlannerName.isEmpty
            || !trimmedPlannerPhone.isEmpty
    }

    /// The arrival time as a clock time, for glancing at on the day.
    var arrivalText: String? {
        arrivalTime?.formatted(.dateTime.hour().minute())
    }

    /// This ceremony's cue book carried over to a new couple on a new day: the
    /// same cues in the same order, with their wording, name notes, reminders
    /// and planned lengths, given fresh ids so the two books never share edits.
    /// Both notes carry over — what the couple asked for and what the officiant
    /// learned afterwards. People, checklist ticks and rehearsal timings start
    /// again for the copy.
    func copyOfCueBook(coupleNames: String,
                       venue: String,
                       date: Date,
                       startTime: Date) -> Ceremony {
        var copy = Ceremony(
            coupleNames: coupleNames,
            venue: venue,
            date: date,
            startTime: startTime
        )
        copy.cues = cues.map {
            CueCard(
                title: $0.title,
                script: $0.script,
                nameNote: $0.nameNote,
                reminder: $0.reminder,
                estimatedDuration: $0.estimatedDuration
            )
        }
        copy.coupleNotes = coupleNotes
        copy.postCeremonyNotes = postCeremonyNotes
        return copy
    }
}

// MARK: - Store (on-device persistence)

final class CeremonyStore: ObservableObject {
    @Published var ceremonies: [Ceremony] = []
    @Published var customTemplates: [CeremonyTemplate] = []
    /// The readings library: every passage saved from a cue book, kept across
    /// weddings.
    @Published var readings: [SavedReading] = []

    private let fileURL: URL
    private let templatesURL: URL
    private let readingsURL: URL

    init() {
        let directory = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0]
        fileURL = directory.appendingPathComponent("ceremonies.json")
        templatesURL = directory.appendingPathComponent("templates.json")
        readingsURL = directory.appendingPathComponent("readings.json")
        load()
        loadTemplates()
        loadReadings()
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([Ceremony].self, from: data)
        else { return }
        ceremonies = decoded
    }

    func save() {
        guard let data = try? JSONEncoder().encode(ceremonies) else { return }
        try? data.write(to: fileURL, options: .atomic)
    }

    // MARK: - Templates

    private func loadTemplates() {
        guard let data = try? Data(contentsOf: templatesURL),
              let decoded = try? JSONDecoder().decode([CeremonyTemplate].self, from: data)
        else { return }
        customTemplates = decoded
    }

    func saveTemplates() {
        guard let data = try? JSONEncoder().encode(customTemplates) else { return }
        try? data.write(to: templatesURL, options: .atomic)
    }

    /// Built-in skeletons first, then the officiant's own, newest first.
    var allTemplates: [CeremonyTemplate] {
        CeremonyTemplate.builtIns + customTemplates.sorted { $0.createdAt > $1.createdAt }
    }

    func addTemplate(_ template: CeremonyTemplate) {
        customTemplates.append(template)
        saveTemplates()
    }

    func renameTemplate(byID id: UUID, to name: String) {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty,
              let index = customTemplates.firstIndex(where: { $0.id == id })
        else { return }
        customTemplates[index].name = trimmed
        saveTemplates()
    }

    func deleteTemplate(_ template: CeremonyTemplate) {
        customTemplates.removeAll { $0.id == template.id }
        saveTemplates()
    }

    // MARK: - Readings library

    private func loadReadings() {
        guard let data = try? Data(contentsOf: readingsURL),
              let decoded = try? JSONDecoder().decode([SavedReading].self, from: data)
        else { return }
        readings = decoded
    }

    func saveReadings() {
        guard let data = try? JSONEncoder().encode(readings) else { return }
        try? data.write(to: readingsURL, options: .atomic)
    }

    func addReading(_ reading: SavedReading) {
        readings.append(reading)
        saveReadings()
    }

    func renameReading(byID id: UUID, title: String, source: String) {
        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty,
              let index = readings.firstIndex(where: { $0.id == id })
        else { return }
        readings[index].title = trimmedTitle
        readings[index].source = source.trimmingCharacters(in: .whitespacesAndNewlines)
        saveReadings()
    }

    func deleteReading(_ reading: SavedReading) {
        readings.removeAll { $0.id == reading.id }
        saveReadings()
    }

    /// How many cue books hold this passage in one of their cues — the count the
    /// library shows on the card.
    func readingUsageCount(_ reading: SavedReading) -> Int {
        let needle = SavedReading.normalised(reading.script)
        guard !needle.isEmpty else { return 0 }
        return ceremonies.reduce(into: 0) { total, ceremony in
            let uses = ceremony.cues.contains { cue in
                SavedReading.normalised(cue.script).contains(needle)
            }
            if uses { total += 1 }
        }
    }

    func add(_ ceremony: Ceremony) {
        ceremonies.append(ceremony)
        save()
    }

    func upsert(_ ceremony: Ceremony) {
        if let index = ceremonies.firstIndex(where: { $0.id == ceremony.id }) {
            ceremonies[index] = ceremony
        } else {
            ceremonies.append(ceremony)
        }
        save()
    }

    func mutate(_ id: UUID, _ change: (inout Ceremony) -> Void) {
        guard let index = ceremonies.firstIndex(where: { $0.id == id }) else { return }
        change(&ceremonies[index])
        save()
    }

    func delete(_ ceremony: Ceremony) {
        ceremonies.removeAll { $0.id == ceremony.id }
        let paperworkDirectory = fileURL.deletingLastPathComponent()
            .appendingPathComponent("Paperwork", isDirectory: true)
            .appendingPathComponent(ceremony.id.uuidString, isDirectory: true)
        try? FileManager.default.removeItem(at: paperworkDirectory)
        save()
    }

    /// Ceremonies whose day is still ahead — or that the officiant moved back
    /// up — soonest first.
    var upcomingCeremonies: [Ceremony] {
        ceremonies
            .filter(\.showsUpcoming)
            .sorted { $0.scheduledStart < $1.scheduledStart }
    }

    /// Ceremonies whose day has passed, most recent first.
    var pastCeremonies: [Ceremony] {
        ceremonies
            .filter { !$0.showsUpcoming }
            .sorted { $0.scheduledStart > $1.scheduledStart }
    }

    /// Every ceremony: the upcoming ones first, then the archive.
    func sortedForDisplay() -> [Ceremony] {
        upcomingCeremonies + pastCeremonies
    }

    /// Moves a ceremony whose day has passed back into the upcoming list, where
    /// it stays pinned until the officiant deletes it.
    func moveToUpcoming(_ ceremony: Ceremony) {
        mutate(ceremony.id) { $0.pinnedToUpcoming = true }
    }

    func binding(for id: UUID) -> Binding<Ceremony> {
        Binding(
            get: { self.ceremonies.first(where: { $0.id == id }) ?? Ceremony() },
            set: { self.upsert($0) }
        )
    }

    func cueBinding(ceremonyID: UUID, cueID: UUID) -> Binding<CueCard> {
        Binding(
            get: {
                self.ceremonies.first(where: { $0.id == ceremonyID })?
                    .cues.first(where: { $0.id == cueID })
                ?? CueCard(title: "", script: "")
            },
            set: { newCue in
                self.mutate(ceremonyID) { ceremony in
                    if let index = ceremony.cues.firstIndex(where: { $0.id == cueID }) {
                        ceremony.cues[index] = newCue
                    }
                }
            }
        )
    }
}

// MARK: - Script parsing

enum ScriptParser {
    private static let sectionKeywords: [(keyword: String, title: String)] = [
        ("processional", "Processional"),
        ("welcome", "Welcome"),
        ("gathering", "Gathering"),
        ("declaration of intent", "Declaration of Intent"),
        ("reading", "Reading"),
        ("charge to the couple", "Charge to the Couple"),
        ("charge", "Charge to the Couple"),
        ("vows", "Vows"),
        ("exchange of vows", "Vows"),
        ("ring exchange", "Ring Exchange"),
        ("exchange of rings", "Ring Exchange"),
        ("unity", "Unity Ritual"),
        ("sand ceremony", "Sand Ceremony"),
        ("candle", "Unity Candle"),
        ("pronouncement", "Pronouncement"),
        ("first kiss", "The Kiss"),
        ("the kiss", "The Kiss"),
        ("blessing", "Blessing"),
        ("prayer", "Prayer"),
        ("closing", "Closing"),
        ("recessional", "Recessional")
    ]

    static func parse(_ raw: String) -> [CueCard] {
        let text = raw
            .replacingOccurrences(of: "\r\n", with: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return [] }

        var paragraphs = text
            .components(separatedBy: "\n\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        if paragraphs.count <= 1 {
            paragraphs = text
                .components(separatedBy: "\n")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
        }

        var cards: [CueCard] = []
        var pendingTitle: String?

        for paragraph in paragraphs {
            let lines = paragraph
                .components(separatedBy: "\n")
                .map { $0.trimmingCharacters(in: .whitespaces) }
                .filter { !$0.isEmpty }
            guard let first = lines.first else { continue }

            let shortTitle = isLikelyTitle(first)

            // A lone short line acts as a heading for the next block.
            if lines.count == 1 && shortTitle {
                pendingTitle = titleCase(first)
                continue
            }

            var title: String
            var script = paragraph

            if lines.count >= 2 && shortTitle {
                title = titleCase(first)
                script = lines.dropFirst().joined(separator: "\n")
            } else {
                title = pendingTitle
                    ?? keywordTitle(for: paragraph)
                    ?? "Cue \(cards.count + 1)"
            }
            pendingTitle = nil
            cards.append(CueCard(title: title, script: script))
        }

        return cards
    }

    static func splitProposal(_ script: String) -> (top: String, bottom: String) {
        let trimmed = script.trimmingCharacters(in: .whitespacesAndNewlines)
        if let range = trimmed.range(of: "\n\n") {
            return (
                String(trimmed[..<range.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines),
                String(trimmed[range.upperBound...]).trimmingCharacters(in: .whitespacesAndNewlines)
            )
        }
        guard trimmed.count > 30 else { return (trimmed, "") }
        let middle = trimmed.index(trimmed.startIndex, offsetBy: trimmed.count / 2)
        var split = middle
        while split < trimmed.endIndex, !trimmed[split].isWhitespace {
            split = trimmed.index(after: split)
        }
        if split >= trimmed.endIndex {
            split = middle
            while split > trimmed.startIndex, !trimmed[trimmed.index(before: split)].isWhitespace {
                split = trimmed.index(before: split)
            }
        }
        return (
            String(trimmed[..<split]).trimmingCharacters(in: .whitespacesAndNewlines),
            String(trimmed[split...]).trimmingCharacters(in: .whitespacesAndNewlines)
        )
    }

    private static func isLikelyTitle(_ line: String) -> Bool {
        let words = line.split(separator: " ")
        guard words.count <= 8 else { return false }
        let terminal = CharacterSet(charactersIn: ".!?:;,")
        guard line.rangeOfCharacter(from: terminal) == nil else { return false }
        return true
    }

    private static func keywordTitle(for paragraph: String) -> String? {
        for entry in sectionKeywords {
            if paragraph.range(of: "\\b\(entry.keyword)",
                               options: [.caseInsensitive, .regularExpression,
                                         .diacriticInsensitive]) != nil {
                return entry.title
            }
        }
        return nil
    }

    private static func titleCase(_ line: String) -> String {
        guard let first = line.first else { return line }
        return first.uppercased() + line.dropFirst()
    }
}