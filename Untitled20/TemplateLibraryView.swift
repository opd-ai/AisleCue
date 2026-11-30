//
//  TemplateLibraryView.swift
//  Untitled20
//

import SwiftUI

// MARK: - Routes

/// A template opened from the library. Carries only the id so the preview
/// always reads the live skeleton from the store.
struct TemplateRoute: Hashable {
    let id: UUID
}

// MARK: - Library

/// Every starting point in one place: the built-in skeletons and the
/// officiant's own saved ones.
struct TemplateLibraryView: View {
    @EnvironmentObject private var store: CeremonyStore

    private var savedTemplates: [CeremonyTemplate] {
        store.customTemplates.sorted { $0.createdAt > $1.createdAt }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 22) {
                intro

                section(title: "Built-in", note: "Read only", templates: CeremonyTemplate.builtIns)
                savedSection
            }
            .padding(.horizontal, 18)
            .padding(.top, 6)
            .padding(.bottom, 28)
        }
        .background(Theme.ivory.ignoresSafeArea())
        .navigationTitle("Template library")
        .navigationBarTitleDisplayMode(.inline)
    }

    private var intro: some View {
        VStack(alignment: .leading, spacing: 6) {
            Text("Every starting point,\nin one place.")
                .font(Theme.serif(.title2))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)

            Text("Tap a template to read its cue order before you commit. The built-in skeletons stay as they are; your own can be renamed or deleted.")
                .font(.footnote)
                .foregroundStyle(Theme.inkSoft)
                .fixedSize(horizontal: false, vertical: true)
                .lineSpacing(2)
        }
        .padding(.top, 4)
    }

    // MARK: - Sections

    private func section(title: String, note: String, templates: [CeremonyTemplate]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader(title: title, note: note)

            ForEach(templates) { template in
                NavigationLink(value: TemplateRoute(id: template.id)) {
                    TemplateLibraryRow(template: template)
                }
                .buttonStyle(.plain)
            }
        }
    }

    private var savedSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionHeader(title: "Yours",
                          note: savedTemplates.isEmpty
                              ? "None yet"
                              : (savedTemplates.count == 1 ? "1 saved" : "\(savedTemplates.count) saved"))

            if savedTemplates.isEmpty {
                emptySavedCard
            } else {
                ForEach(savedTemplates) { template in
                    NavigationLink(value: TemplateRoute(id: template.id)) {
                        TemplateLibraryRow(template: template)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private func sectionHeader(title: String, note: String) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 8) {
            Text(title.uppercased())
                .font(.caption2.weight(.bold))
                .kerning(1.4)
                .foregroundStyle(Theme.inkSoft)

            Rectangle()
                .fill(Theme.gold.opacity(0.35))
                .frame(height: 1)

            Text(note)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Theme.ink.opacity(0.35))
                .lineLimit(1)
        }
    }

    private var emptySavedCard: some View {
        HStack(alignment: .top, spacing: 11) {
            Image(systemName: "bookmark")
                .font(.footnote)
                .foregroundStyle(Theme.gold)
                .padding(.top, 2)

            VStack(alignment: .leading, spacing: 4) {
                Text("No saved skeletons yet")
                    .font(Theme.serif(.subheadline))
                    .foregroundStyle(Theme.ink)

                Text("Open a ceremony and choose Save as template from its menu to keep a structure you've refined.")
                    .font(.caption)
                    .foregroundStyle(Theme.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineSpacing(2)
            }

            Spacer(minLength: 0)
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.ink.opacity(0.02), in: RoundedRectangle(cornerRadius: 14))
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .strokeBorder(Theme.ink.opacity(0.12),
                              style: StrokeStyle(lineWidth: 1.2, dash: [5, 4]))
        )
    }
}

// MARK: - Library row

struct TemplateLibraryRow: View {
    let template: CeremonyTemplate

    var body: some View {
        HStack(spacing: 0) {
            Rectangle()
                .fill(template.isBuiltIn ? Theme.gold : Theme.ink.opacity(0.18))
                .frame(width: 4)

            VStack(alignment: .leading, spacing: 7) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(template.name)
                        .font(Theme.serif(.headline, weight: .semibold))
                        .foregroundStyle(Theme.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)

                    Spacer(minLength: 4)

                    Text(template.cueCountText)
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.gold)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Theme.goldSoft, in: Capsule())
                        .fixedSize()
                }

                if !template.summary.isEmpty {
                    Text(template.summary)
                        .font(.footnote)
                        .foregroundStyle(Theme.inkSoft)
                        .lineLimit(2)
                        .fixedSize(horizontal: false, vertical: true)
                }

                if !template.sectionListText.isEmpty {
                    Text(template.sectionListText)
                        .font(.caption2)
                        .foregroundStyle(Theme.ink.opacity(0.4))
                        .lineLimit(2)
                }

                HStack(spacing: 6) {
                    Image(systemName: template.isBuiltIn ? "book.closed" : "bookmark")
                        .font(.caption2)
                    Text(template.isBuiltIn ? "Built-in skeleton" : "Saved from a ceremony")
                        .font(.caption2.weight(.semibold))

                    Spacer(minLength: 0)

                    Image(systemName: "chevron.right")
                        .font(.caption2.weight(.semibold))
                        .foregroundStyle(Theme.ink.opacity(0.28))
                }
                .foregroundStyle(template.isBuiltIn ? Theme.ink.opacity(0.4) : Theme.gold)
            }
            .padding(.vertical, 13)
            .padding(.horizontal, 13)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 14))
        .shadow(color: .black.opacity(0.05), radius: 6, y: 2)
        .contentShape(Rectangle())
    }
}

// MARK: - Preview

/// One skeleton, read before starting from it. Built-ins can only be read;
/// a saved skeleton's name and existence are the officiant's to change.
struct TemplatePreviewView: View {
    let template: CeremonyTemplate
    var onStart: (Ceremony) -> Void

    @EnvironmentObject private var store: CeremonyStore
    @Environment(\.dismiss) private var dismiss

    @State private var showingRename = false
    @State private var confirmingDelete = false
    @State private var showingNew = false
    @State private var startedCeremony: Ceremony?

    /// The live copy, so a rename shows at once. Falls back to the skeleton
    /// the screen was opened with while it closes after a delete.
    private var live: CeremonyTemplate {
        store.allTemplates.first(where: { $0.id == template.id }) ?? template
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header
                cueOrder
            }
            .padding(.horizontal, 18)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .background(Theme.ivory.ignoresSafeArea())
        .navigationTitle(live.isBuiltIn ? "Built-in template" : "Saved template")
        .navigationBarTitleDisplayMode(.inline)
        .safeAreaInset(edge: .bottom) { startBar }
        .toolbar {
            if !live.isBuiltIn {
                ToolbarItem(placement: .topBarTrailing) {
                    Menu {
                        Button {
                            showingRename = true
                        } label: {
                            Label("Rename template", systemImage: "pencil")
                        }
                        Button(role: .destructive) {
                            confirmingDelete = true
                        } label: {
                            Label("Delete template", systemImage: "trash")
                        }
                    } label: {
                        Image(systemName: "ellipsis.circle")
                    }
                    .accessibilityLabel("Template actions")
                }
            }
        }
        .sheet(isPresented: $showingRename) {
            RenameTemplateSheet(currentName: live.name) { newName in
                store.renameTemplate(byID: live.id, to: newName)
            }
            .tint(Theme.gold)
        }
        .alert("Delete “\(live.name)”?", isPresented: $confirmingDelete) {
            Button("Delete", role: .destructive) { deleteTemplate() }
            Button("Cancel", role: .cancel) { }
        } message: {
            Text("The skeleton is removed from the library. Ceremonies you already started from it keep every cue.")
        }
        .sheet(isPresented: $showingNew, onDismiss: deliverStartedCeremony) {
            NewCeremonyView(preselectedTemplateID: template.id) { ceremony in
                startedCeremony = ceremony
            }
            .environmentObject(store)
            .tint(Theme.gold)
        }
    }

    // MARK: - Header

    private var header: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                Text(live.isBuiltIn ? "Built in" : "Saved skeleton")
                    .font(.caption2.weight(.bold))
                    .kerning(1.2)
                    .foregroundStyle(live.isBuiltIn ? Theme.inkSoft : Theme.gold)

                Spacer(minLength: 4)

                Text(live.cueCountText)
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Theme.gold)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(Theme.goldSoft, in: Capsule())
                    .fixedSize()
            }

            Text(live.name)
                .font(Theme.serif(.title))
                .foregroundStyle(Theme.ink)
                .fixedSize(horizontal: false, vertical: true)

            if !live.summary.isEmpty {
                Text(live.summary)
                    .font(.subheadline)
                    .foregroundStyle(Theme.inkSoft)
                    .fixedSize(horizontal: false, vertical: true)
                    .lineSpacing(3)
            }

            HStack(spacing: 6) {
                Image(systemName: live.isBuiltIn ? "lock" : "calendar")
                    .font(.caption2)

                Text(live.isBuiltIn
                     ? "Read only — built-in skeletons can't be changed"
                     : "Saved \(live.createdAt.formatted(.dateTime.month(.abbreviated).day()))")
                    .font(.caption2)

                Spacer(minLength: 0)
            }
            .foregroundStyle(Theme.ink.opacity(0.4))
            .padding(.top, 2)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 16))
        .shadow(color: .black.opacity(0.05), radius: 8, y: 2)
    }

    // MARK: - Cue order

    private var cueOrder: some View {
        VStack(alignment: .leading, spacing: 9) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text("CUE ORDER")
                    .font(.caption2.weight(.bold))
                    .kerning(1.4)
                    .foregroundStyle(Theme.inkSoft)

                Rectangle()
                    .fill(Theme.gold.opacity(0.35))
                    .frame(height: 1)

                Text(live.cues.count == 1 ? "1 section" : "\(live.cues.count) sections")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(Theme.ink.opacity(0.35))
                    .lineLimit(1)
            }
            .padding(.top, 2)

            ForEach(Array(live.cues.enumerated()), id: \.element.id) { index, cue in
                cueRow(number: index + 1, title: cue.title)
            }
        }
    }

    private func cueRow(number: Int, title: String) -> some View {
        HStack(spacing: 12) {
            Text("\(number)")
                .font(.caption.weight(.bold))
                .foregroundStyle(Theme.gold)
                .frame(width: 24, height: 24)
                .overlay(Circle().strokeBorder(Theme.gold.opacity(0.55), lineWidth: 1.1))

            Text(title.isEmpty ? "Untitled cue" : title)
                .font(Theme.serif(.body, weight: .medium))
                .foregroundStyle(Theme.ink)
                .lineLimit(1)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, 13)
        .padding(.vertical, 11)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Theme.card)
        .clipShape(RoundedRectangle(cornerRadius: 12))
        .shadow(color: .black.opacity(0.03), radius: 4, y: 1)
    }

    // MARK: - Start bar

    private var startBar: some View {
        VStack(spacing: 8) {
            Text("Starts a new cue book from this skeleton")
                .font(.caption2)
                .foregroundStyle(Theme.inkSoft)

            Button {
                showingNew = true
            } label: {
                Label("Start a ceremony", systemImage: "plus")
                    .font(.headline)
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 13)
                    .background(Theme.gold, in: Capsule())
                    .shadow(color: Theme.gold.opacity(0.3), radius: 8, y: 3)
            }
            .buttonStyle(.plain)
            .disabled(live.cues.isEmpty)
            .opacity(live.cues.isEmpty ? 0.5 : 1)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 10)
        .background(.ultraThinMaterial)
    }

    // MARK: - Actions

    private func deliverStartedCeremony() {
        guard let ceremony = startedCeremony else { return }
        startedCeremony = nil
        onStart(ceremony)
    }

    private func deleteTemplate() {
        store.deleteTemplate(template)
        dismiss()
    }
}

// MARK: - Rename sheet

struct RenameTemplateSheet: View {
    var onSave: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var name: String

    init(currentName: String, onSave: @escaping (String) -> Void) {
        self.onSave = onSave
        _name = State(initialValue: currentName)
    }

    private var trimmed: String {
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
                    Text("The cues themselves don't change — only the name this skeleton is listed under.")
                        .font(.footnote)
                        .foregroundStyle(Theme.inkSoft)
                }
            }
            .scrollContentBackground(.hidden)
            .background(Theme.ivory)
            .navigationTitle("Rename template")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        onSave(trimmed)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                    .disabled(trimmed.isEmpty)
                }
            }
        }
    }
}
