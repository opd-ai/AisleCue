//
//  CeremonyNotesCard.swift
//  Untitled20
//

import SwiftUI

/// A private-to-this-ceremony space for the couple's requests and sensitivities.
struct CeremonyNotesCard: View {
    @Binding var notes: String

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Label("Notes", systemImage: "pencil.line")
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.gold)

            ZStack(alignment: .topLeading) {
                if notes.isEmpty {
                    Text("A reading they love, a name to say just right, or something to handle gently…")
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
                    .frame(minHeight: 92)
                    .accessibilityLabel("Notes from the couple")
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }
}
