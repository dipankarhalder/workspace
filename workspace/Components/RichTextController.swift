import AppKit
import Combine
import SwiftUI
import UniformTypeIdentifiers

enum RichTextStyle: String, CaseIterable, Identifiable {
    case normal = "Normal text"
    case title = "Title"
    case subtitle = "Subtitle"
    case heading1 = "Heading 1"
    case heading2 = "Heading 2"
    case heading3 = "Heading 3"

    var id: Self { self }

    var fontSize: CGFloat {
        switch self {
        case .normal: return 13
        case .title: return 24
        case .subtitle: return 16
        case .heading1: return 20
        case .heading2: return 17
        case .heading3: return 15
        }
    }

    var isBold: Bool {
        switch self {
        case .normal, .subtitle: return false
        case .title, .heading1, .heading2, .heading3: return true
        }
    }
}

final class RichTextController: ObservableObject {
    weak var textView: NSTextView?

    @Published var textStyle: RichTextStyle = .normal
    @Published var fontFamily: String = "Arial"
    @Published var fontSize: CGFloat = 13
    @Published var isBold: Bool = false
    @Published var isItalic: Bool = false
    @Published var isUnderline: Bool = false
    @Published var textColor: Color = .primary
    @Published var highlightColor: Color = .clear
    @Published var alignment: NSTextAlignment = .left
    @Published var lineSpacingMultiple: CGFloat = 1.15

    static let availableFonts: [String] = [
        "Arial",
        "Helvetica Neue",
        "Georgia",
        "Times New Roman",
        "Courier New",
        "Menlo"
    ]

    func syncStateFromSelection() {
        guard let textView else { return }
        let attrs: [NSAttributedString.Key: Any]
        if textView.selectedRange().length > 0,
           textView.selectedRange().location < textView.textStorage?.length ?? 0,
           let storage = textView.textStorage {
            attrs = storage.attributes(at: textView.selectedRange().location, effectiveRange: nil)
        } else {
            attrs = textView.typingAttributes
        }

        if let font = attrs[.font] as? NSFont {
            let traits = NSFontManager.shared.traits(of: font)
            let nextBold = traits.contains(.boldFontMask)
            let nextItalic = traits.contains(.italicFontMask)
            let nextSize = round(font.pointSize)
            if isBold != nextBold { isBold = nextBold }
            if isItalic != nextItalic { isItalic = nextItalic }
            if fontSize != nextSize { fontSize = nextSize }
            if let matched = Self.availableFonts.first(where: { font.familyName == $0 || font.fontName.contains($0) }),
               fontFamily != matched {
                fontFamily = matched
            }
            let nextStyle = RichTextStyle.allCases.first { abs($0.fontSize - font.pointSize) < 0.5 } ?? .normal
            if textStyle != nextStyle { textStyle = nextStyle }
        }

        let nextUnderline = (attrs[.underlineStyle] as? Int ?? 0) != 0
        if isUnderline != nextUnderline { isUnderline = nextUnderline }

        if let fg = attrs[.foregroundColor] as? NSColor {
            let nextColor = Color(nsColor: fg)
            if textColor != nextColor { textColor = nextColor }
        }
        let nextHighlight: Color = (attrs[.backgroundColor] as? NSColor).map { Color(nsColor: $0) } ?? .clear
        if highlightColor != nextHighlight { highlightColor = nextHighlight }

        if let style = attrs[.paragraphStyle] as? NSParagraphStyle {
            if alignment != style.alignment { alignment = style.alignment }
            let nextSpacing = style.lineHeightMultiple > 0 ? style.lineHeightMultiple : 1.15
            if lineSpacingMultiple != nextSpacing { lineSpacingMultiple = nextSpacing }
        }
    }

    // MARK: - Font & Style

    func applyStyle(_ style: RichTextStyle) {
        textStyle = style
        fontSize = style.fontSize
        isBold = style.isBold
        updateFontOnSelection { current in
            var target = NSFont(name: self.fontFamily, size: style.fontSize) ?? NSFont.systemFont(ofSize: style.fontSize)
            if style.isBold {
                target = NSFontManager.shared.convert(target, toHaveTrait: .boldFontMask)
            }
            if NSFontManager.shared.traits(of: current).contains(.italicFontMask) {
                target = NSFontManager.shared.convert(target, toHaveTrait: .italicFontMask)
            }
            return target
        }
    }

    func applyFontFamily(_ family: String) {
        fontFamily = family
        updateFontOnSelection { current in
            let traits = NSFontManager.shared.traits(of: current)
            var next = NSFont(name: family, size: current.pointSize) ?? NSFont.systemFont(ofSize: current.pointSize)
            if traits.contains(.boldFontMask) {
                next = NSFontManager.shared.convert(next, toHaveTrait: .boldFontMask)
            }
            if traits.contains(.italicFontMask) {
                next = NSFontManager.shared.convert(next, toHaveTrait: .italicFontMask)
            }
            return next
        }
    }

    func changeFontSize(by delta: CGFloat) {
        setFontSize(max(8, min(72, fontSize + delta)))
    }

    func setFontSize(_ newSize: CGFloat) {
        let clamped = max(8, min(72, newSize))
        fontSize = clamped
        updateFontOnSelection { current in
            NSFontManager.shared.convert(current, toSize: clamped)
        }
    }

    func toggleBold() {
        toggleTrait(.boldFontMask)
    }

    func toggleItalic() {
        toggleTrait(.italicFontMask)
    }

    func toggleUnderline() {
        let nextValue = isUnderline ? 0 : NSUnderlineStyle.single.rawValue
        isUnderline.toggle()
        applyAttribute(.underlineStyle, value: nextValue == 0 ? nil : nextValue)
    }

    func applyTextColor(_ color: Color) {
        textColor = color
        applyAttribute(.foregroundColor, value: NSColor(color))
    }

    func applyHighlightColor(_ color: Color?) {
        if let color {
            highlightColor = color
            applyAttribute(.backgroundColor, value: NSColor(color))
        } else {
            highlightColor = .clear
            applyAttribute(.backgroundColor, value: nil)
        }
    }

    // MARK: - Links & Images

    func insertLink(urlString: String, displayText: String) {
        guard let textView,
              let url = URL(string: normalizedURL(urlString)) else { return }

        let range = textView.selectedRange()
        let label = displayText.trimmingCharacters(in: .whitespacesAndNewlines)

        if range.length > 0, let storage = textView.textStorage {
            storage.addAttribute(.link, value: url, range: range)
        } else {
            let linkText = label.isEmpty ? url.absoluteString : label
            var attrs = textView.typingAttributes
            attrs[.link] = url
            let attrString = NSAttributedString(string: linkText, attributes: attrs)
            textView.insertText(attrString, replacementRange: range)
        }
        textView.didChangeText()
    }

    func insertImageFromPicker() {
        let panel = NSOpenPanel()
        panel.allowedContentTypes = [.image]
        panel.canChooseFiles = true
        panel.canChooseDirectories = false
        panel.allowsMultipleSelection = false

        guard panel.runModal() == .OK,
              let url = panel.url,
              let image = NSImage(contentsOf: url),
              let textView else { return }

        let maxWidth: CGFloat = max(220, textView.bounds.width - 36)
        let originalSize = image.size
        if originalSize.width > maxWidth, originalSize.width > 0 {
            let ratio = maxWidth / originalSize.width
            image.size = NSSize(width: originalSize.width * ratio, height: originalSize.height * ratio)
        }

        let attachment = NSTextAttachment()
        attachment.image = image
        let imageString = NSMutableAttributedString(attachment: attachment)
        imageString.append(NSAttributedString(string: "\n", attributes: textView.typingAttributes))

        textView.insertText(imageString, replacementRange: textView.selectedRange())
        textView.didChangeText()
    }

    // MARK: - Paragraph, Lists & Indentation

    func setAlignment(_ alignment: NSTextAlignment) {
        self.alignment = alignment
        updateParagraphStyle { style in
            style.alignment = alignment
        }
    }

    func setLineSpacing(_ multiple: CGFloat) {
        lineSpacingMultiple = multiple
        updateParagraphStyle { style in
            style.lineHeightMultiple = multiple
        }
    }

    func adjustIndent(by delta: CGFloat) {
        updateParagraphStyle { style in
            let nextHead = max(0, style.headIndent + delta)
            let nextFirst = max(0, style.firstLineHeadIndent + delta)
            style.headIndent = nextHead
            style.firstLineHeadIndent = nextFirst
        }
    }

    func toggleListPrefix(_ kind: ListPrefixKind) {
        guard let textView, let storage = textView.textStorage else { return }
        let selectedRange = textView.selectedRange()
        let fullString = storage.string as NSString
        let lineRange = fullString.lineRange(for: selectedRange)
        let block = fullString.substring(with: lineRange)
        let lines = block.components(separatedBy: "\n")

        var number = 1
        let updatedLines = lines.enumerated().map { index, line -> String in
            if index == lines.count - 1 && line.isEmpty && block.hasSuffix("\n") {
                return ""
            }
            let stripped = stripExistingListPrefix(from: line)
            switch kind {
            case .checklist:
                return line.hasPrefix("☐ ") || line.hasPrefix("☑ ") ? stripped : "☐ " + stripped
            case .bulleted:
                return line.hasPrefix("• ") ? stripped : "• " + stripped
            case .numbered:
                let isNumbered = line.range(of: #"^\d+\.\s"#, options: .regularExpression) != nil
                defer { number += 1 }
                return isNumbered ? stripped : "\(number). " + stripped
            }
        }

        let replacement = updatedLines.joined(separator: "\n")
        if textView.shouldChangeText(in: lineRange, replacementString: replacement) {
            storage.replaceCharacters(in: lineRange, with: replacement)
            textView.didChangeText()
        }
    }

    func clearFormatting() {
        guard let textView else { return }
        let defaultFont = NSFont(name: "Arial", size: 13) ?? NSFont.systemFont(ofSize: 13)
        let defaultParagraph = NSMutableParagraphStyle()
        defaultParagraph.alignment = .left
        defaultParagraph.lineHeightMultiple = 1.15

        let defaults: [NSAttributedString.Key: Any] = [
            .font: defaultFont,
            .foregroundColor: NSColor.labelColor,
            .paragraphStyle: defaultParagraph
        ]

        let range = textView.selectedRange()
        if range.length > 0, let storage = textView.textStorage {
            storage.setAttributes(defaults, range: range)
            textView.didChangeText()
        }
        textView.typingAttributes = defaults
        syncStateFromSelection()
    }

    // MARK: - Helpers

    enum ListPrefixKind {
        case checklist
        case bulleted
        case numbered
    }

    private func stripExistingListPrefix(from line: String) -> String {
        var result = line
        for prefix in ["☐ ", "☑ ", "• "] {
            if result.hasPrefix(prefix) {
                result.removeFirst(prefix.count)
                return result
            }
        }
        if let match = result.range(of: #"^\d+\.\s"#, options: .regularExpression) {
            result.removeSubrange(match)
        }
        return result
    }

    private func normalizedURL(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") {
            return trimmed
        }
        return "https://" + trimmed
    }

    private func toggleTrait(_ trait: NSFontTraitMask) {
        updateFontOnSelection { current in
            let hasTrait = NSFontManager.shared.traits(of: current).contains(trait)
            return hasTrait
                ? NSFontManager.shared.convert(current, toNotHaveTrait: trait)
                : NSFontManager.shared.convert(current, toHaveTrait: trait)
        }
        syncStateFromSelection()
    }

    private func updateFontOnSelection(_ transform: (NSFont) -> NSFont) {
        guard let textView else { return }
        let range = textView.selectedRange()
        if range.length > 0, let storage = textView.textStorage {
            storage.beginEditing()
            storage.enumerateAttribute(.font, in: range) { value, subrange, _ in
                let current = (value as? NSFont) ?? (textView.typingAttributes[.font] as? NSFont) ?? NSFont.systemFont(ofSize: 13)
                storage.addAttribute(.font, value: transform(current), range: subrange)
            }
            storage.endEditing()
            textView.didChangeText()
        } else {
            let current = (textView.typingAttributes[.font] as? NSFont) ?? NSFont.systemFont(ofSize: 13)
            textView.typingAttributes[.font] = transform(current)
        }
    }

    private func applyAttribute(_ key: NSAttributedString.Key, value: Any?) {
        guard let textView else { return }
        let range = textView.selectedRange()
        if range.length > 0, let storage = textView.textStorage {
            if let value {
                storage.addAttribute(key, value: value, range: range)
            } else {
                storage.removeAttribute(key, range: range)
            }
            textView.didChangeText()
        } else {
            if let value {
                textView.typingAttributes[key] = value
            } else {
                textView.typingAttributes.removeValue(forKey: key)
            }
        }
    }

    private func updateParagraphStyle(_ mutate: (NSMutableParagraphStyle) -> Void) {
        guard let textView else { return }
        let range = textView.selectedRange()
        if let storage = textView.textStorage, storage.length > 0 {
            let fullString = storage.string as NSString
            let targetRange = fullString.lineRange(for: range)
            storage.beginEditing()
            storage.enumerateAttribute(.paragraphStyle, in: targetRange) { value, subrange, _ in
                let style = ((value as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle) ?? NSMutableParagraphStyle()
                mutate(style)
                storage.addAttribute(.paragraphStyle, value: style, range: subrange)
            }
            storage.endEditing()
            textView.didChangeText()
        }

        let typingStyle = ((textView.typingAttributes[.paragraphStyle] as? NSParagraphStyle)?.mutableCopy() as? NSMutableParagraphStyle) ?? NSMutableParagraphStyle()
        mutate(typingStyle)
        textView.typingAttributes[.paragraphStyle] = typingStyle
    }
}
