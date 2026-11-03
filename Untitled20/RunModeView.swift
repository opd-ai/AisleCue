//
//  RunModeView.swift
//  Untitled20
//

import SwiftUI
import UIKit

struct RunModeView: View {
    let ceremonyID: UUID

    @EnvironmentObject private var store: CeremonyStore
    @Environment(\.dismiss) private var dismiss
    @State private var index = 0
    @State private var chromeDimmed = false

    private var ceremony: Ceremony {
        store.ceremonies.first(where: { $0.id == ceremonyID }) ?? Ceremony()
    }

    private var cues: [CueCard] { ceremony.cues }
    private var count: Int { cues.count }
    private var current: CueCard? {
        guard index < count else { return nil }
        return cues[index]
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
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
        }
    }

    // MARK: - Stage

    private var stage: some View {
        VStack(spacing: 0) {
            topBar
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
            Text(ceremony.displayTitle)
                .font(.subheadline)
                .foregroundStyle(Theme.nightText.opacity(0.45))
                .lineLimit(1)
            Spacer()
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .opacity(chromeDimmed ? 0 : 1)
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
            if count <= 24 {
                progressDots
            } else {
                Text("\(index + 1) / \(count)")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Theme.nightText.opacity(0.5))
            }
            Spacer()

            stepButton(icon: "chevron.right", enabled: index < count - 1) { advance() }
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
        guard index < count - 1 else { return }
        index += 1
    }

    private func back() {
        guard index > 0 else { return }
        index -= 1
    }
}