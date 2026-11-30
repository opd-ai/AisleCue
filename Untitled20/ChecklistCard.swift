//
//  ChecklistCard.swift
//  Untitled20
//

import SwiftUI

// MARK: - Day-of checklist card

/// The things the ceremony cannot start without, on the ceremony screen:
/// pre-filled with the usual kit, ticked off with a tap and extended with the
/// officiant's own items.
struct DayChecklistCard: View {
    let items: [ChecklistItem]
    var onToggle: (UUID) -> Void
    var onAdd: (String) -> Void
    var onRemove: (UUID) -> Void

    @State private var draft = ""
    @State private var isPruning = false

    private var readyCount: Int {
        items.filter(\.isReady).count
    }

    private var fraction: CGFloat {
        guard !items.isEmpty else { return 0 }
        return CGFloat(readyCount) / CGFloat(items.count)
    }

    private var progressText: String {
        items.isEmpty ? "Nothing ready yet" : "\(readyCount) of \(items.count) ready"
    }

    private var trimmedDraft: String {
        draft.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 13) {
            header
            progressLine

            if items.isEmpty {
                emptyState
            } else {
                itemRows
            }

            addField
        }
        .padding(16)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Label("Day-of checklist", systemImage: "checklist")
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.gold)

            Spacer(minLength: 8)

            if !items.isEmpty {
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) { isPruning.toggle() }
                } label: {
                    Image(systemName: isPruning ? "checkmark" : "minus.circle")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.gold)
                        .padding(.horizontal, 9)
                        .padding(.vertical, 4)
                        .background(Theme.goldSoft, in: Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(isPruning ? "Done removing items" : "Remove items")
            }
        }
    }

    // MARK: - Progress

    private var progressLine: some View {
        VStack(alignment: .leading, spacing: 7) {
            Text(progressText)
                .font(.footnote.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(Theme.inkSoft)

            GeometryReader { proxy in
                ZStack(alignment: .leading) {
                    Capsule()
                        .fill(Theme.ink.opacity(0.07))
                    Capsule()
                        .fill(Theme.gold.opacity(0.8))
                        .frame(width: proxy.size.width * fraction)
                }
            }
            .frame(height: 4)
            .animation(.easeInOut(duration: 0.22), value: fraction)
        }
    }

    // MARK: - Items

    private var itemRows: some View {
        VStack(spacing: 2) {
            ForEach(items) { item in
                itemRow(item)
            }
        }
    }

    private func itemRow(_ item: ChecklistItem) -> some View {
        HStack(spacing: 8) {
            Button {
                withAnimation(.easeInOut(duration: 0.16)) { onToggle(item.id) }
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: item.isReady ? "checkmark.circle.fill" : "circle")
                        .font(.system(size: 18, weight: .regular))
                        .foregroundStyle(item.isReady ? Theme.gold : Theme.ink.opacity(0.25))

                    Text(item.title)
                        .font(.subheadline)
                        .foregroundStyle(item.isReady ? Theme.inkSoft : Theme.ink)
                        .strikethrough(item.isReady, color: Theme.inkSoft.opacity(0.7))
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    Spacer(minLength: 0)
                }
                .padding(.vertical, 6)
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityValue(item.isReady ? "Ready" : "Not ready")

            if isPruning {
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) { onRemove(item.id) }
                } label: {
                    Image(systemName: "minus.circle.fill")
                        .font(.system(size: 17))
                        .foregroundStyle(Color.red.opacity(0.75))
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Remove \(item.title)")
            }
        }
        .contextMenu {
            Button(role: .destructive) {
                onRemove(item.id)
            } label: {
                Label("Remove item", systemImage: "trash")
            }
        }
    }

    private var emptyState: some View {
        Text("Nothing on the list. Add what you need in hand on the day — the licence, the rings, the reader's copy.")
            .font(.subheadline)
            .foregroundStyle(Theme.inkSoft)
            .fixedSize(horizontal: false, vertical: true)
    }

    // MARK: - Add an item

    private var addField: some View {
        HStack(spacing: 8) {
            TextField("Add an item…", text: $draft)
                .font(.subheadline)
                .foregroundStyle(Theme.ink)
                .submitLabel(.done)
                .onSubmit(addDraft)

            Button {
                addDraft()
            } label: {
                Image(systemName: "plus.circle.fill")
                    .font(.system(size: 20))
                    .foregroundStyle(trimmedDraft.isEmpty ? Theme.ink.opacity(0.18) : Theme.gold)
            }
            .buttonStyle(.plain)
            .disabled(trimmedDraft.isEmpty)
            .accessibilityLabel("Add item")
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(Theme.ink.opacity(0.045), in: Capsule())
    }

    private func addDraft() {
        guard !trimmedDraft.isEmpty else { return }
        onAdd(trimmedDraft)
        draft = ""
    }
}
