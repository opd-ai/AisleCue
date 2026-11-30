//
//  CueBookPDF.swift
//  Untitled20
//
//  On-device rendering of a ceremony cue book as a printable / shareable PDF.
//

import SwiftUI
import UIKit

// MARK: - Exported document

/// A freshly rendered cue book PDF, ready to be handed to the share sheet.
struct ExportedCueBook: Identifiable {
    let id = UUID()
    let url: URL
}

// MARK: - Share sheet

struct ShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

// MARK: - Palette

private enum PDFPalette {
    static let ink = UIColor(red: 0.164, green: 0.137, blue: 0.113, alpha: 1)
    static let inkSoft = UIColor(red: 0.164, green: 0.137, blue: 0.113, alpha: 0.58)
    static let gold = UIColor(red: 0.729, green: 0.549, blue: 0.263, alpha: 1)
    static let paper = UIColor(red: 0.992, green: 0.984, blue: 0.966, alpha: 1)
    static let edge = UIColor(red: 0.164, green: 0.137, blue: 0.113, alpha: 0.14)
}

// MARK: - Fonts

private enum PDFFont {
    static func serif(_ size: CGFloat, _ weight: UIFont.Weight = .regular) -> UIFont {
        let base = UIFont.systemFont(ofSize: size, weight: weight)
        guard let descriptor = base.fontDescriptor.withDesign(.serif) else { return base }
        return UIFont(descriptor: descriptor, size: size)
    }

    static func sans(_ size: CGFloat, _ weight: UIFont.Weight = .regular) -> UIFont {
        UIFont.systemFont(ofSize: size, weight: weight)
    }
}

// MARK: - Cue book renderer

final class CueBookPDFBuilder {

    // MARK: Geometry

    private let pageSize = CGSize(width: 612, height: 792)   // US Letter
    private let pageMargin: CGFloat = 56
    private let cardPadding: CGFloat = 20
    private let cardSpacing: CGFloat = 14
    private let badgeSize: CGFloat = 28
    private let badgeGap: CGFloat = 12
    private let noteInset: CGFloat = 12
    private let noteTopSpacing: CGFloat = 12
    private let noteSpacing: CGFloat = 10
    private let scriptLineSpacing: CGFloat = 4

    private var contentWidth: CGFloat { pageSize.width - pageMargin * 2 }
    private var contentTop: CGFloat { pageMargin }
    private var bodyBottom: CGFloat { pageSize.height - 66 }
    private var badgeColumn: CGFloat { badgeSize + badgeGap + 1 }

    private var rendererContext: UIGraphicsPDFRendererContext?
    private var pageIndex = 0
    private var cursorY: CGFloat = 0
    private var documentTitle = ""

    // MARK: Entry point

    /// Renders the ceremony's cue book to a PDF in the temporary directory.
    func makePDF(for ceremony: Ceremony) -> URL? {
        documentTitle = ceremony.displayTitle
        pageIndex = 0
        cursorY = contentTop

        let format = UIGraphicsPDFRendererFormat()
        format.documentInfo = [
            kCGPDFContextTitle as String: "\(ceremony.displayTitle) — Cue book",
            kCGPDFContextAuthor as String: "AisleCue",
            kCGPDFContextCreator as String: "AisleCue"
        ]

        let renderer = UIGraphicsPDFRenderer(
            bounds: CGRect(origin: .zero, size: pageSize),
            format: format
        )

        let data = renderer.pdfData { context in
            self.rendererContext = context
            self.newPage()
            self.drawTitlePage(ceremony)

            if !ceremony.cues.isEmpty {
                self.newPage()
                for (index, cue) in ceremony.cues.enumerated() {
                    self.drawCue(number: index + 1, cue: cue)
                }
            }

            self.drawPageFooter()
            self.rendererContext = nil
        }

        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent(self.fileName(for: ceremony))
        do {
            try data.write(to: url, options: .atomic)
            return url
        } catch {
            return nil
        }
    }

    // MARK: Pages

    private func newPage() {
        if pageIndex > 0 { drawPageFooter() }
        rendererContext?.beginPage()
        pageIndex += 1
        cursorY = contentTop
    }

    private func drawPageFooter() {
        guard pageIndex > 1 else { return }   // the title page is not numbered
        let y = pageSize.height - 52
        drawRule(at: y - 12)
        draw(attributed(documentTitle, font: PDFFont.sans(8.5), color: PDFPalette.inkSoft),
             in: CGRect(x: pageMargin, y: y, width: contentWidth - 70, height: 11))
        draw(attributed("\(pageIndex)", font: PDFFont.sans(8.5, .semibold),
                        color: PDFPalette.inkSoft, alignment: .right),
             in: CGRect(x: pageMargin + contentWidth - 70, y: y, width: 70, height: 11))
    }

    // MARK: Title page

    private func drawTitlePage(_ ceremony: Ceremony) {
        var y = contentTop + 24

        draw(attributed("AISLECUE", font: PDFFont.sans(10.5, .semibold),
                        color: PDFPalette.gold, kern: 4),
             in: CGRect(x: pageMargin, y: y, width: contentWidth, height: 14))
        y += 24

        PDFPalette.gold.setFill()
        UIBezierPath(rect: CGRect(x: pageMargin, y: y, width: 46, height: 1.6)).fill()
        y += 36

        let title = attributed(ceremony.displayTitle, font: PDFFont.serif(36, .semibold),
                               color: PDFPalette.ink, lineSpacing: 3)
        let titleHeight = height(title, width: contentWidth)
        draw(title, in: CGRect(x: pageMargin, y: y, width: contentWidth, height: titleHeight))
        y += titleHeight + 18

        draw(attributed("CEREMONY CUE BOOK", font: PDFFont.sans(9.5, .semibold),
                        color: PDFPalette.inkSoft, kern: 2.6),
             in: CGRect(x: pageMargin, y: y, width: contentWidth, height: 13))
        y += 30

        drawRule(at: y)
        y += 28

        let cueText = ceremony.cues.isEmpty
            ? "No cue cards"
            : (ceremony.cues.count == 1 ? "1 cue card" : "\(ceremony.cues.count) cue cards")

        var rows: [(String, String)] = [
            ("DATE", ceremony.date.formatted(.dateTime.weekday(.wide).month(.wide).day().year())),
            ("START", ceremony.startTime.formatted(.dateTime.hour().minute()))
        ]
        let venue = ceremony.venue.trimmingCharacters(in: .whitespacesAndNewlines)
        if !venue.isEmpty { rows.append(("VENUE", venue)) }
        rows.append(("CUE BOOK", cueText))

        let labelColumn: CGFloat = 96
        let valueX = pageMargin + labelColumn
        let valueWidth = contentWidth - labelColumn

        for (label, value) in rows {
            draw(attributed(label, font: PDFFont.sans(8, .semibold),
                            color: PDFPalette.gold, kern: 1.8),
                 in: CGRect(x: pageMargin, y: y + 4, width: labelColumn, height: 11))
            let valueText = attributed(value, font: PDFFont.serif(14), color: PDFPalette.ink, lineSpacing: 2)
            let valueHeight = height(valueText, width: valueWidth)
            draw(valueText, in: CGRect(x: valueX, y: y, width: valueWidth, height: valueHeight))
            y += max(valueHeight, 15) + 15
        }

        let notes = ceremony.coupleNotes.trimmingCharacters(in: .whitespacesAndNewlines)
        if !notes.isEmpty {
            draw(attributed("NOTES", font: PDFFont.sans(8, .semibold),
                            color: PDFPalette.gold, kern: 1.8),
                 in: CGRect(x: pageMargin, y: y + 4, width: labelColumn, height: 11))
            let noteText = attributed(notes, font: PDFFont.serif(12),
                                      color: PDFPalette.ink, lineSpacing: 2)
            let noteHeight = height(noteText, width: valueWidth)
            draw(noteText, in: CGRect(x: valueX, y: y, width: valueWidth, height: noteHeight))
            y += max(noteHeight, 15) + 15
        }

        let footerRuleY = max(pageSize.height - 120, y + 8)
        drawRule(at: footerRuleY)
        let exported = "Exported \(Date().formatted(.dateTime.day().month(.wide).year())) · AisleCue"
        draw(attributed(exported, font: PDFFont.sans(8.5), color: PDFPalette.inkSoft),
             in: CGRect(x: pageMargin, y: footerRuleY + 11, width: contentWidth, height: 12))
    }

    // MARK: Cue cards

    private func drawCue(number: Int, cue: CueCard) {
        let innerWidth = contentWidth - cardPadding * 2
        let titleWidth = innerWidth - badgeColumn

        let titleText = cue.title.trimmingCharacters(in: .whitespacesAndNewlines)
        let title = attributed(titleText.isEmpty ? "Untitled cue" : titleText,
                               font: PDFFont.serif(17, .semibold),
                               color: PDFPalette.ink,
                               lineSpacing: 2)
        let titleHeight = height(title, width: titleWidth)
        let headerHeight = max(badgeSize, titleHeight)
        let continuedHeight: CGFloat = 11

        let notes = noteBlocks(for: cue, width: innerWidth)
        let notesHeight = notes.isEmpty
            ? 0
            : noteTopSpacing + notes.reduce(0) { $0 + $1.height } + CGFloat(notes.count - 1) * noteSpacing

        // Split the script into lines that can flow onto following pages.
        let fullPageBody = bodyBottom - contentTop
        let fixedForFullPage = cardPadding * 2 + headerHeight + 11
        let capacity = max(90, fullPageBody - fixedForFullPage - notesHeight - 6)
        let chunks = scriptChunks(cue.script, width: innerWidth, maxHeight: capacity)

        // Never let a card start with a sliver of space left on the page.
        if cursorY > contentTop + 1, bodyBottom - cursorY < 110 {
            newPage()
        }

        var index = 0
        var isFirstSegment = true

        while true {
            let headerH = isFirstSegment ? headerHeight : continuedHeight
            let gapAfterHeader: CGFloat = isFirstSegment ? 11 : 8
            let base = cardPadding * 2 + headerH + (chunks.isEmpty ? 0 : gapAfterHeader)

            if chunks.isEmpty, notesHeight > 0,
               cursorY > contentTop + 1,
               base + notesHeight > bodyBottom - cursorY {
                newPage()
            }

            var available = bodyBottom - cursorY
            var chosen: [ScriptChunk] = []
            var scriptUsed: CGFloat = 0
            var segmentComplete = false

            while index < chunks.count {
                let chunk = chunks[index]
                let space = chosen.isEmpty ? 0 : chunk.spaceBefore
                let span = chunk.height + space
                let willBeLast = index == chunks.count - 1
                let needed = base + scriptUsed + span + (willBeLast ? notesHeight : 0)

                if needed <= available {
                    chosen.append(chunk)
                    scriptUsed += span
                    index += 1
                    if willBeLast { segmentComplete = true }
                    continue
                }

                if chosen.isEmpty, cursorY > contentTop + 1 {
                    newPage()
                    available = bodyBottom - cursorY
                    continue
                }

                if chosen.isEmpty {
                    // A single line too tall for any page: place it and move on.
                    chosen.append(chunk)
                    scriptUsed += span
                    index += 1
                    if willBeLast { segmentComplete = true }
                }
                break
            }

            if index >= chunks.count { segmentComplete = true }

            let segmentHeight = base + scriptUsed + (segmentComplete ? notesHeight : 0)
            let rect = CGRect(x: pageMargin, y: cursorY, width: contentWidth, height: segmentHeight)

            drawCard(rect: rect,
                     number: number,
                     title: title,
                     titleWidth: titleWidth,
                     titleHeight: titleHeight,
                     isFirstSegment: isFirstSegment,
                     headerHeight: headerH,
                     gapAfterHeader: chunks.isEmpty ? 0 : gapAfterHeader,
                     chunks: chosen,
                     notes: segmentComplete ? notes : [],
                     innerWidth: innerWidth)

            cursorY = rect.maxY + cardSpacing
            isFirstSegment = false

            if segmentComplete || index >= chunks.count { break }
            newPage()
        }
    }

    private func drawCard(rect: CGRect,
                          number: Int,
                          title: NSAttributedString,
                          titleWidth: CGFloat,
                          titleHeight: CGFloat,
                          isFirstSegment: Bool,
                          headerHeight: CGFloat,
                          gapAfterHeader: CGFloat,
                          chunks: [ScriptChunk],
                          notes: [NoteBlock],
                          innerWidth: CGFloat) {
        let card = UIBezierPath(roundedRect: rect, cornerRadius: 12)
        PDFPalette.paper.setFill()
        card.fill()
        PDFPalette.edge.setStroke()
        card.lineWidth = 0.8
        card.stroke()

        let context = UIGraphicsGetCurrentContext()
        context?.saveGState()
        card.addClip()
        PDFPalette.gold.setFill()
        UIBezierPath(rect: CGRect(x: rect.minX, y: rect.minY, width: 3.5, height: rect.height)).fill()
        context?.restoreGState()

        let textX = rect.minX + cardPadding
        var y = rect.minY + cardPadding

        if isFirstSegment {
            let badgeRect = CGRect(x: textX + 1, y: y, width: badgeSize, height: badgeSize)
            drawBadge(number: number, in: badgeRect)
            draw(title, in: CGRect(x: badgeRect.maxX + badgeGap,
                                   y: y + (badgeSize - titleHeight) / 2,
                                   width: titleWidth,
                                   height: titleHeight))
        } else {
            draw(attributed("CUE \(number) · CONTINUED",
                            font: PDFFont.sans(8.5, .semibold),
                            color: PDFPalette.gold,
                            kern: 1.8),
                 in: CGRect(x: textX, y: y + 1, width: innerWidth, height: 11))
        }
        y += headerHeight + gapAfterHeader

        for (offset, chunk) in chunks.enumerated() {
            if offset > 0 { y += chunk.spaceBefore }
            draw(chunk.text, in: CGRect(x: textX, y: y, width: innerWidth, height: chunk.height))
            y += chunk.height
        }

        guard !notes.isEmpty else { return }
        y += noteTopSpacing

        for (offset, block) in notes.enumerated() {
            if offset > 0 { y += noteSpacing }
            block.barColor.setFill()
            UIBezierPath(rect: CGRect(x: textX, y: y + 1, width: 2, height: max(0, block.height - 2))).fill()
            draw(block.labelText,
                 in: CGRect(x: textX + noteInset, y: y,
                            width: innerWidth - noteInset, height: block.labelHeight))
            draw(block.valueText,
                 in: CGRect(x: textX + noteInset, y: y + block.labelHeight + 3,
                            width: innerWidth - noteInset, height: block.valueHeight))
            y += block.height
        }
    }

    private func drawBadge(number: Int, in rect: CGRect) {
        let circle = UIBezierPath(ovalIn: rect.insetBy(dx: 0.5, dy: 0.5))
        PDFPalette.gold.withAlphaComponent(0.55).setStroke()
        circle.lineWidth = 1.2
        circle.stroke()

        let text = attributed("\(number)", font: PDFFont.serif(12, .semibold), color: PDFPalette.gold)
        let size = text.size()
        draw(text, in: CGRect(x: rect.midX - size.width / 2,
                              y: rect.midY - size.height / 2,
                              width: size.width + 2,
                              height: size.height))
    }

    // MARK: Notes

    private struct NoteBlock {
        let labelText: NSAttributedString
        let valueText: NSAttributedString
        let labelHeight: CGFloat
        let valueHeight: CGFloat
        let barColor: UIColor

        var height: CGFloat { labelHeight + 3 + valueHeight }
    }

    private func noteBlocks(for cue: CueCard, width: CGFloat) -> [NoteBlock] {
        var blocks: [NoteBlock] = []

        let nameNote = cue.nameNote.trimmingCharacters(in: .whitespacesAndNewlines)
        if !nameNote.isEmpty {
            blocks.append(makeNote(label: "NAME NOTE", value: nameNote,
                                   labelColor: PDFPalette.gold,
                                   barColor: PDFPalette.gold,
                                   width: width - noteInset))
        }

        let reminder = cue.reminder.trimmingCharacters(in: .whitespacesAndNewlines)
        if !reminder.isEmpty {
            blocks.append(makeNote(label: "REMINDER", value: reminder,
                                   labelColor: PDFPalette.inkSoft,
                                   barColor: PDFPalette.ink.withAlphaComponent(0.32),
                                   width: width - noteInset))
        }

        return blocks
    }

    private func makeNote(label: String,
                          value: String,
                          labelColor: UIColor,
                          barColor: UIColor,
                          width: CGFloat) -> NoteBlock {
        let labelText = attributed(label, font: PDFFont.sans(7.8, .semibold),
                                   color: labelColor, kern: 1.7)
        let valueText = attributed(value, font: PDFFont.serif(11.5),
                                   color: PDFPalette.ink.withAlphaComponent(0.85),
                                   lineSpacing: 2)
        return NoteBlock(labelText: labelText,
                         valueText: valueText,
                         labelHeight: height(labelText, width: width),
                         valueHeight: height(valueText, width: width),
                         barColor: barColor)
    }

    // MARK: Script flow

    private struct ScriptChunk {
        let text: NSAttributedString
        let height: CGFloat
        let spaceBefore: CGFloat
    }

    private var scriptAttributes: [NSAttributedString.Key: Any] {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = scriptLineSpacing
        paragraph.lineBreakMode = .byWordWrapping
        return [
            .font: PDFFont.serif(12.5),
            .foregroundColor: PDFPalette.ink.withAlphaComponent(0.88),
            .paragraphStyle: paragraph
        ]
    }

    private func scriptChunks(_ script: String, width: CGFloat, maxHeight: CGFloat) -> [ScriptChunk] {
        let normalized = script
            .replacingOccurrences(of: "\r\n", with: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !normalized.isEmpty else { return [] }

        var chunks: [ScriptChunk] = []
        var spaceForNextLine: CGFloat = 0

        for rawLine in normalized.components(separatedBy: "\n") {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.isEmpty {
                if !chunks.isEmpty {
                    spaceForNextLine = max(spaceForNextLine, 10)
                }
                continue
            }

            let pieces = splitIfNeeded(line, width: width, maxHeight: maxHeight)
            for (offset, piece) in pieces.enumerated() {
                let text = NSAttributedString(string: piece, attributes: scriptAttributes)
                chunks.append(ScriptChunk(text: text,
                                          height: height(text, width: width),
                                          spaceBefore: offset == 0 ? spaceForNextLine : scriptLineSpacing))
            }
            spaceForNextLine = scriptLineSpacing
        }

        return chunks
    }

    private func splitIfNeeded(_ line: String, width: CGFloat, maxHeight: CGFloat) -> [String] {
        let full = NSAttributedString(string: line, attributes: scriptAttributes)
        guard maxHeight > 0, height(full, width: width) > maxHeight else { return [line] }

        var pieces: [String] = []
        var current = ""

        for word in line.split(separator: " ", omittingEmptySubsequences: false) {
            let candidate = current.isEmpty ? String(word) : current + " " + word
            if !current.isEmpty {
                let measured = NSAttributedString(string: candidate, attributes: scriptAttributes)
                if height(measured, width: width) > maxHeight {
                    pieces.append(current)
                    current = String(word)
                    continue
                }
            }
            current = candidate
        }
        if !current.isEmpty { pieces.append(current) }
        return pieces.isEmpty ? [line] : pieces
    }

    // MARK: Drawing helpers

    private func attributed(_ text: String,
                            font: UIFont,
                            color: UIColor,
                            lineSpacing: CGFloat = 0,
                            kern: CGFloat = 0,
                            alignment: NSTextAlignment = .left) -> NSAttributedString {
        let paragraph = NSMutableParagraphStyle()
        paragraph.lineSpacing = lineSpacing
        paragraph.alignment = alignment
        paragraph.lineBreakMode = .byWordWrapping
        return NSAttributedString(string: text, attributes: [
            .font: font,
            .foregroundColor: color,
            .kern: kern,
            .paragraphStyle: paragraph
        ])
    }

    private func height(_ text: NSAttributedString, width: CGFloat) -> CGFloat {
        guard width > 0 else { return 0 }
        let bounds = text.boundingRect(with: CGSize(width: width, height: .greatestFiniteMagnitude),
                                       options: [.usesLineFragmentOrigin, .usesFontLeading],
                                       context: nil)
        return ceil(bounds.height)
    }

    private func draw(_ text: NSAttributedString, in rect: CGRect) {
        text.draw(with: rect,
                  options: [.usesLineFragmentOrigin, .usesFontLeading],
                  context: nil)
    }

    private func drawRule(at y: CGFloat) {
        PDFPalette.edge.setFill()
        UIBezierPath(rect: CGRect(x: pageMargin, y: y, width: contentWidth, height: 0.7)).fill()
    }

    // MARK: File name

    private func fileName(for ceremony: Ceremony) -> String {
        let invalid = CharacterSet(charactersIn: "/\\:?%*|\"<>")
        var name = ceremony.displayTitle
            .components(separatedBy: invalid)
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if name.isEmpty { name = "Ceremony" }
        return "\(name) - Cue book.pdf"
    }
}
