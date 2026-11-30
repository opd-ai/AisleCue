//
//  RehearsalTimingCard.swift
//  Untitled20
//

import SwiftUI

struct RehearsalTimingCard: View {
    let cues: [CueCard]
    let result: RehearsalResult?
    var onStart: () -> Void
    var onClear: () -> Void

    private var longest: TimeInterval {
        guard let result else { return 0 }
        return cues.compactMap { result.duration(for: $0.id) }.max() ?? 0
    }

    private var timedCueCount: Int {
        guard let result else { return 0 }
        return cues.filter { result.duration(for: $0.id) != nil }.count
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            header

            if result != nil {
                timingRows
                clearButton
            } else {
                emptyState
            }
        }
        .padding(16)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 5, y: 2)
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Label("Rehearsal timing", systemImage: "stopwatch")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Theme.gold)

                Spacer(minLength: 8)

                if let result {
                    Text(result.totalText)
                        .font(Theme.serif(.title2, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .monospacedDigit()
                }
            }

            if let result {
                Text("Total · timed \(result.recordedText)")
                    .font(.caption)
                    .foregroundStyle(Theme.inkSoft)
            }
        }
    }

    // MARK: - Per-cue timings

    private var timingRows: some View {
        VStack(spacing: 10) {
            ForEach(Array(cues.enumerated()), id: \.element.id) { index, cue in
                timingRow(index: index, cue: cue)
            }
        }
    }

    private func timingRow(index: Int, cue: CueCard) -> some View {
        let duration = result?.duration(for: cue.id)

        return VStack(alignment: .leading, spacing: 5) {
            HStack(spacing: 8) {
                Text("\(index + 1)")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Theme.gold)
                    .frame(width: 16, alignment: .leading)

                Text(cue.title.isEmpty ? "Untitled cue" : cue.title)
                    .font(.subheadline)
                    .foregroundStyle(Theme.ink)
                    .lineLimit(1)

                Spacer(minLength: 8)

                Text(duration.map { DurationFormat.clock($0) } ?? "—")
                    .font(.system(.subheadline, design: .rounded, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(duration == nil ? Theme.inkSoft : Theme.ink)
            }

            if let duration, longest > 0 {
                GeometryReader { proxy in
                    ZStack(alignment: .leading) {
                        Capsule()
                            .fill(Theme.ink.opacity(0.07))
                        Capsule()
                            .fill(Theme.gold.opacity(0.7))
                            .frame(width: max(4, proxy.size.width * min(1, duration / longest)))
                    }
                }
                .frame(height: 4)
                .padding(.leading, 24)
            }
        }
    }

    // MARK: - Empty state & reset

    private var emptyState: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text(cues.isEmpty
                 ? "Add cues to this ceremony, then rehearse it to time every section."
                 : "Time a rehearsal to see how long each cue and the whole ceremony take.")
                .font(.subheadline)
                .foregroundStyle(Theme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)

            Button {
                onStart()
            } label: {
                Label("Start rehearsal", systemImage: "stopwatch")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Theme.gold)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 9)
                    .background(Theme.goldSoft, in: Capsule())
            }
            .buttonStyle(.plain)
            .disabled(cues.isEmpty)
            .opacity(cues.isEmpty ? 0.4 : 1)
        }
    }

    private var clearButton: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("\(timedCueCount) of \(cues.count) cues timed")
                .font(.caption)
                .foregroundStyle(Theme.inkSoft)

            HStack(spacing: 8) {
                Button {
                    onStart()
                } label: {
                    Label("Rehearse again", systemImage: "arrow.clockwise")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Theme.gold)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Theme.goldSoft, in: Capsule())
                }
                .buttonStyle(.plain)

                Button(role: .destructive) {
                    onClear()
                } label: {
                    Label("Clear timings", systemImage: "trash")
                        .font(.footnote.weight(.semibold))
                        .foregroundStyle(Color.red.opacity(0.75))
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Color.red.opacity(0.08), in: Capsule())
                }
                .buttonStyle(.plain)
            }
        }
    }
}
