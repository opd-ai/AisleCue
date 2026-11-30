//
//  CueSearchView.swift
//  Untitled20
//

import SwiftUI

/// The search screen reached from a ceremony's menu: type a word or phrase and
/// every cue holding it is listed in book order, each with its matching line in
/// place and the term picked out. Picking a result hands the cue back and closes.
struct CueSearchView: View {
    let cues: [CueCard]
    var ceremonyTitle: String = ""
    /// The cue the officiant picked, handed back as the screen closes.
    var onOpen: (UUID) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @FocusState private var searchFocused: Bool

    private var term: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var hits: [CueSearchHit] {
        CueSearch.hits(in: cues, query: term)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 0) {
                header
                results
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
            .background(Theme.ivory)
            .navigationTitle("Find in cue book")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
        }
        .tint(Theme.gold)
        .onAppear {
            // The screen is made for typing, so the keyboard is already up.
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                searchFocused = true
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            searchField

            if !hits.isEmpty {
                countLine
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
    }

    private var searchField: some View {
        HStack(spacing: 8) {
            Image(systemName: "magnifyingglass")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Theme.gold)

            TextField("Search this cue book", text: $query)
                .focused($searchFocused)
                .foregroundStyle(Theme.ink)
                .autocorrectionDisabled()
                .textInputAutocapitalization(.never)
                .submitLabel(.search)

            if !query.isEmpty {
                Button {
                    query = ""
                    searchFocused = true
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .font(.body)
                        .foregroundStyle(Theme.ink.opacity(0.28))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Clear search")
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 11)
        .background(Theme.card, in: Capsule())
        .overlay(
            Capsule()
                .strokeBorder(Theme.gold.opacity(0.25), lineWidth: 1)
        )
    }

    private var countLine: some View {
        HStack(spacing: 5) {
            Text(hitCountText)
                .foregroundStyle(Theme.inkSoft)
            Text("“\(term)”")
                .foregroundStyle(Theme.gold)
                .lineLimit(1)
            Spacer(minLength: 0)
        }
        .font(.footnote.weight(.semibold))
        .padding(.horizontal, 4)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(hitCountText) \(term)")
    }

    private var hitCountText: String {
        hits.count == 1 ? "1 cue matches" : "\(hits.count) cues match"
    }

    // MARK: - Results

    @ViewBuilder
    private var results: some View {
        if term.isEmpty {
            placeholder
        } else if hits.isEmpty {
            emptyState
        } else {
            List {
                ForEach(hits) { hit in
                    Button {
                        open(hit)
                    } label: {
                        CueSearchResultRow(hit: hit, term: term)
                    }
                    .buttonStyle(.plain)
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
                    .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                }
            }
            .listStyle(.plain)
            .scrollContentBackground(.hidden)
            .scrollDismissesKeyboard(.interactively)
        }
    }

    private var placeholder: some View {
        VStack(spacing: 10) {
            Image(systemName: "magnifyingglass")
                .font(.system(size: 32, weight: .light))
                .foregroundStyle(Theme.gold.opacity(0.65))

            Text("Search the whole book")
                .font(Theme.serif(.title3))
                .foregroundStyle(Theme.ink)

            Text("Type a word or phrase to find it in any cue's title, script, name note or reminder.")
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 36)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.bottom, 60)
    }

    private var emptyState: some View {
        VStack(spacing: 10) {
            Image(systemName: "doc.text.magnifyingglass")
                .font(.system(size: 30, weight: .light))
                .foregroundStyle(Theme.ink.opacity(0.25))

            Text("No cue holds that phrase")
                .font(Theme.serif(.title3))
                .foregroundStyle(Theme.ink)
                .multilineTextAlignment(.center)

            Text(emptyMessage)
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)
                .multilineTextAlignment(.center)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.horizontal, 32)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(.bottom, 60)
    }

    private var emptyMessage: String {
        let book = ceremonyTitle.isEmpty ? "this cue book" : "“\(ceremonyTitle)”"
        return "Nothing in \(book) matches “\(term)”. Try a shorter word or a different spelling."
    }

    // MARK: - Actions

    private func open(_ hit: CueSearchHit) {
        onOpen(hit.cueID)
        dismiss()
    }
}

// MARK: - Result row

/// One matching cue, laid out like a cue card from the book with the matching
/// lines under its title.
struct CueSearchResultRow: View {
    let hit: CueSearchHit
    let term: String

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            Text("\(hit.number)")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Theme.gold)
                .frame(width: 28, height: 28)
                .overlay(Circle().strokeBorder(Theme.gold.opacity(0.6), lineWidth: 1.2))
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(CueSearch.highlighted(hit.title.isEmpty ? "Untitled cue" : hit.title,
                                               term: term))
                        .font(Theme.serif(.headline, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(2)

                    Spacer(minLength: 6)

                    Image(systemName: "chevron.right")
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Theme.ink.opacity(0.25))
                }

                ForEach(hit.lines.indices, id: \.self) { index in
                    matchLine(hit.lines[index])
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(14)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
        .contentShape(Rectangle())
    }

    private func matchLineLabel(_ line: CueSearchHit.Line) -> some View {
        Text(line.field.label.uppercased())
            .font(.caption2.weight(.bold))
            .tracking(0.6)
            .foregroundStyle(Theme.inkSoft.opacity(0.85))
    }

    private func matchLine(_ line: CueSearchHit.Line) -> some View {
        HStack(alignment: .top, spacing: 7) {
            Image(systemName: line.field.icon)
                .font(.caption2)
                .foregroundStyle(line.field.tint)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 2) {
                matchLineLabel(line)

                Text(CueSearch.highlighted(line.text, term: term))
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink.opacity(0.82))
                    .lineSpacing(2)
                    .lineLimit(3)
            }
        }
    }
}

#Preview {
    CueSearchView(
        cues: [
            CueCard(title: "Welcome",
                    script: "Dearly beloved, we are gathered here today to join Chloe and Marcus in marriage.",
                    nameNote: "",
                    reminder: "Hand mic to reader"),
            CueCard(title: "Vows",
                    script: "I, Chloe, take you, Marcus, to be my partner in life. I promise to laugh with you in good times and hold your hand through the hard ones.",
                    nameNote: "Saoirse = SUR-sha",
                    reminder: "")
        ],
        ceremonyTitle: "Chloe & Marcus"
    ) { _ in }
}
