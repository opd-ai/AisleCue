//
//  PostCeremonyNotesCard.swift
//  Untitled20
//

import SwiftUI

/// What came after the ceremony: who to follow up with, how it went, what to do
/// differently next time. Kept deliberately apart from the couple's notes, which
/// are about what they asked for beforehand.
struct PostCeremonyNotesCard: View {
    @Binding var notes: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            header

            Rectangle()
                .fill(Theme.ink.opacity(0.08))
                .frame(height: 1)

            editor

            Text("Follow-ups, how it went, what to remember next time. Saved on this device as you type.")
                .font(.footnote)
                .foregroundStyle(Theme.inkSoft.opacity(0.85))
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }

    private var header: some View {
        HStack(spacing: 6) {
            Image(systemName: "checkmark.seal")
                .font(.caption.weight(.semibold))
                .foregroundStyle(Theme.gold)

            Text("After the ceremony")
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.inkSoft)

            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.isHeader)
    }

    private var editor: some View {
        ZStack(alignment: .topLeading) {
            if notes.isEmpty {
                Text("Who to thank or follow up with, how the vows landed, or the one thing to change next time…")
                    .font(.subheadline)
                    .foregroundStyle(Theme.inkSoft.opacity(0.75))
                    .padding(.top, 8)
                    .padding(.leading, 5)
                    .accessibilityHidden(true)
            }

            TextEditor(text: $notes)
                .font(.subheadline)
                .foregroundStyle(Theme.ink)
                .scrollContentBackground(.hidden)
                .frame(minHeight: 96)
                .accessibilityLabel("After the ceremony note")
        }
    }
}
