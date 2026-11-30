//
//  RunModeView.swift
//  Untitled20
//

import SwiftUI
import UIKit

enum RunModeKind {
    case performance
    case rehearsal

    var isRehearsal: Bool { self == .rehearsal }
}

struct RunModeView: View {
    let ceremonyID: UUID
    var kind: RunModeKind = .performance

    @EnvironmentObject private var store: CeremonyStore
    @Environment(\.dismiss) private var dismiss
    @State private var index = 0
    @State private var chromeDimmed = false
    @State private var session = RehearsalSession()

    private var isRehearsal: Bool { kind.isRehearsal }

    private var ceremony: Ceremony {
        store.ceremonies.first(where: { $0.id == ceremonyID }) ?? Ceremony()
    }

    private var cues: [CueCard] { ceremony.cues }
    private var count: Int { cues.count }
    private var current: CueCard? {
        guard index < count else { return nil }
        return cues[index]
    }

    /// The ceremony's running order in clock times.
    private var plan: [PlannedCue] {
        CueSchedule.plan(for: ceremony)
    }

    private var currentPlanned: PlannedCue? {
        let plan = self.plan
        guard plan.indices.contains(index) else { return nil }
        return plan[index]
    }

    var body: some View {
        ZStack {
            Theme.night.ignoresSafeArea()

            if count == 0 {
                ContentUnavailableView(
                    "No cues yet",
                    systemImage: "theatermasks",
                    description: Text("Add cues to this ceremony before running it.")
                )
            } else {
                stage
            }
        }
        .foregroundStyle(Theme.nightText)
        .tint(Theme.gold)
        .overlay(alignment: .topTrailing) { dimToggle }
        .onAppear {
            UIApplication.shared.isIdleTimerDisabled = true
            index = min(index, max(count - 1, 0))
            startSessionIfNeeded()
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    // MARK: - Stage

    private var stage: some View {
        VStack(spacing: 0) {
            topBar
            if isRehearsal {
                timingStrip
            }
            cueArea
            bottomBar
        }
        .animation(.easeInOut(duration: 0.25), value: index)
    }

    private var topBar: some View {
        HStack(spacing: 12) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
                    .font(.body.weight(.semibold))
                    .padding(10)
                    .background(Color.white.opacity(0.1), in: Circle())
            }

            VStack(alignment: .leading, spacing: 4) {
                Text(ceremony.displayTitle)
                    .font(.subheadline)
                    .foregroundStyle(Theme.nightText.opacity(0.45))
                    .lineLimit(1)

                if let planned = currentPlanned {
                    plannedTime(planned)
                }
            }
            // Keep clear of the dim toggle floating in the top trailing corner.
            .padding(.trailing, isRehearsal ? 0 : 40)

            Spacer(minLength: 8)

            if isRehearsal {
                Button {
                    finishRehearsal()
                } label: {
                    Text("Finish")
                        .font(.footnote.weight(.bold))
                        .foregroundStyle(Theme.gold)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 7)
                        .background(Theme.gold.opacity(0.16), in: Capsule())
                }
                .buttonStyle(.plain)
                .fixedSize()
                .padding(.trailing, 44)
            }
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .opacity(chromeDimmed ? 0 : 1)
    }

    // MARK: - Planned start

    /// The cue's planned clock time, with how far off the plan the ceremony is,
    /// so a glance answers "how far behind are we?".
    private func plannedTime(_ planned: PlannedCue) -> some View {
        TimelineView(.periodic(from: .now, by: 15)) { context in
            HStack(spacing: 6) {
                Image(systemName: "clock")
                    .font(.caption2.weight(.bold))
                    .foregroundStyle(Theme.gold.opacity(0.85))

                Text(CueSchedule.clockLabel(for: planned.start))
                    .font(.system(.footnote, design: .rounded, weight: .bold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.nightText.opacity(0.85))

                if showsDrift(planned, now: context.date) {
                    driftBadge(drift: CueSchedule.drift(for: planned, now: context.date))
                }
            }
            .animation(.easeInOut(duration: 0.25), value: index)
        }
    }

    private func driftBadge(drift: TimeInterval) -> some View {
        let tint = driftTint(drift)

        return Text(CueSchedule.driftLabel(for: drift))
            .font(.caption2.weight(.bold))
            .monospacedDigit()
            .foregroundStyle(tint)
            .padding(.horizontal, 7)
            .padding(.vertical, 3)
            .background(tint.opacity(0.16), in: Capsule())
    }

    /// Comparing the clock with the plan only means something on the day itself;
    /// previewing run mode weeks early shouldn't claim the wedding is hours late.
    private func showsDrift(_ planned: PlannedCue, now: Date) -> Bool {
        guard !isRehearsal else { return false }
        return Calendar.current.isDate(now, inSameDayAs: planned.start)
    }

    private func driftTint(_ drift: TimeInterval) -> Color {
        if drift >= 30 { return Theme.runningLate }
        if drift <= -30 { return Theme.runningAhead }
        return Theme.gold
    }

    // MARK: - Rehearsal timing

    private var timingStrip: some View {
        TimelineView(.periodic(from: .now, by: 1)) { context in
            timingContent(now: context.date)
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 8)
        .opacity(chromeDimmed ? 0 : 1)
    }

    private func timingContent(now: Date) -> some View {
        HStack(spacing: 14) {
            HStack(spacing: 6) {
                Image(systemName: "stopwatch")
                Text("Rehearsal")
            }
            .font(.footnote.weight(.bold))
            .foregroundStyle(Theme.gold)

            Spacer(minLength: 6)

            timingStat(title: "This cue", value: DurationFormat.clock(cueElapsed(at: now)))
            Rectangle()
                .fill(Theme.nightText.opacity(0.18))
                .frame(width: 1, height: 22)
            timingStat(title: "Total", value: DurationFormat.clock(session.elapsedTotal(at: now)))
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(Color.white.opacity(0.07), in: RoundedRectangle(cornerRadius: 14))
    }

    private func timingStat(title: String, value: String) -> some View {
        VStack(alignment: .trailing, spacing: 1) {
            Text(title)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.nightText.opacity(0.45))
            Text(value)
                .font(.system(.subheadline, design: .rounded, weight: .semibold))
                .monospacedDigit()
                .foregroundStyle(Theme.nightText)
        }
    }

    private var cueArea: some View {
        ScrollView {
            if let cue = current {
                cueContent(cue)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .id(index)
                    .transition(.opacity)
            }
        }
        .contentMargins(.vertical, 24)
        .onTapGesture { withAnimation(.easeInOut(duration: 0.25)) { advance() } }
        .simultaneousGesture(swipeGesture)
        .animation(.easeInOut(duration: 0.25), value: index)
    }

    private func cueContent(_ cue: CueCard) -> some View {
        VStack(alignment: .leading, spacing: 26) {
            Text("Cue \(index + 1) of \(count)")
                .font(.footnote.weight(.bold))
                .foregroundStyle(Theme.gold)

            Text(cue.title.isEmpty ? "Untitled cue" : cue.title)
                .font(.system(size: 38, weight: .bold, design: .serif))
                .lineLimit(3)

            if !cue.script.isEmpty {
                Text(cue.script)
                    .font(.system(size: 26, weight: .medium, design: .serif))
                    .lineSpacing(10)
            }

            if !cue.nameNote.isEmpty || !cue.reminder.isEmpty {
                Rectangle()
                    .fill(Theme.nightText.opacity(0.15))
                    .frame(height: 1)

                if !cue.nameNote.isEmpty {
                    annotation(icon: "text.bubble", label: "Say it right", text: cue.nameNote)
                }
                if !cue.reminder.isEmpty {
                    annotation(icon: "bell", label: "Remember", text: cue.reminder)
                }
            }
        }
        .padding(.horizontal, 22)
        .padding(.vertical, 12)
    }

    private func annotation(icon: String, label: String, text: String) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                Image(systemName: icon)
                Text(label)
            }
            .font(.subheadline.weight(.bold))
            .foregroundStyle(Theme.gold)

            Text(text)
                .font(.system(size: 22, weight: .semibold, design: .serif))
                .lineSpacing(6)
        }
    }

    private var bottomBar: some View {
        HStack(spacing: 12) {
            stepButton(icon: "chevron.left", enabled: index > 0) { back() }

            Spacer()
            if isRehearsal {
                Text("Finish to save")
                    .font(.footnote.weight(.regular))
                    .foregroundStyle(Theme.nightText.opacity(0.4))
            } else if count <= 24 {
                progressDots
            } else {
                Text("\(index + 1) / \(count)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.nightText.opacity(0.5))
            }
            Spacer()

            if isRehearsal && index == count - 1 {
                Button {
                    finishRehearsal()
                } label: {
                    Label("Finish", systemImage: "checkmark")
                        .font(.footnote.weight(.bold))
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .background(Theme.gold, in: Capsule())
                        .foregroundStyle(Theme.night)
                }
                .accessibilityLabel("Finish rehearsal and save timings")
            } else {
                stepButton(icon: "chevron.right", enabled: index < count - 1) { advance() }
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 12)
        .padding(.bottom, 6)
        .opacity(chromeDimmed ? 0 : 1)
    }

    private func stepButton(icon: String, enabled: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .padding(.horizontal, 18)
                .padding(.vertical, 11)
                .background(.ultraThinMaterial, in: Capsule())
        }
        .disabled(!enabled)
        .opacity(enabled ? 1 : 0.3)
    }

    private var progressDots: some View {
        HStack(spacing: 5) {
            ForEach(0..<count, id: \.self) { i in
                Capsule()
                    .fill(i == index ? Theme.gold : Theme.nightText.opacity(0.25))
                    .frame(width: i == index ? 18 : 6, height: 6)
                    .animation(.easeInOut(duration: 0.25), value: index)
            }
        }
    }

    private var dimToggle: some View {
        Button {
            withAnimation(.easeInOut(duration: 0.25)) { chromeDimmed.toggle() }
        } label: {
            Image(systemName: chromeDimmed ? "eye" : "eye.slash")
                .font(.body.weight(.semibold))
                .padding(10)
                .background(Color.white.opacity(0.1), in: Circle())
                .opacity(chromeDimmed ? 0.35 : 1)
        }
        .padding(.trailing, 16)
        .padding(.top, 6)
    }

    // MARK: - Gestures & navigation

    private var swipeGesture: some Gesture {
        DragGesture(minimumDistance: 30).onEnded { value in
            guard abs(value.translation.height) < 60 else { return }
            if value.translation.width < -30 {
                withAnimation(.easeInOut(duration: 0.25)) { advance() }
            } else if value.translation.width > 30 {
                withAnimation(.easeInOut(duration: 0.25)) { back() }
            }
        }
    }

    private func advance() {
        move(to: index + 1)
    }

    private func back() {
        move(to: index - 1)
    }

    private func move(to newIndex: Int) {
        guard newIndex >= 0, newIndex < count else { return }
        if isRehearsal {
            let now = Date()
            session.endCue(at: now)
            session.begin(cueID: cues[newIndex].id, at: now)
        }
        index = newIndex
    }

    // MARK: - Rehearsal timing state

    private func startSessionIfNeeded() {
        guard isRehearsal, index < count else { return }
        let now = Date()
        session = RehearsalSession(startedAt: now)
        session.begin(cueID: cues[index].id, at: now)
    }

    private func cueElapsed(at date: Date) -> TimeInterval {
        guard index < count else { return 0 }
        return session.elapsed(for: cues[index].id, at: date)
    }

    private func finishRehearsal() {
        guard isRehearsal, index < count else { return }
        let now = Date()
        session.endCue(at: now)
        let result = session.result(for: cues.map(\.id), at: now)
        store.mutate(ceremonyID) { $0.rehearsal = result }
        dismiss()
    }
}
