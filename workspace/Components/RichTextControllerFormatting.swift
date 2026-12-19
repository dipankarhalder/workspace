import AppKit
import SwiftUI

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

extension RichTextController {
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

    func stripExistingListPrefix(from line: String) -> String {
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

    func normalizedURL(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.hasPrefix("http://") || trimmed.hasPrefix("https://") {
            return trimmed
        }
        return "https://" + trimmed
    }

    func toggleTrait(_ trait: NSFontTraitMask) {
        updateFontOnSelection { current in
            let hasTrait = NSFontManager.shared.traits(of: current).contains(trait)
            return hasTrait
                ? NSFontManager.shared.convert(current, toNotHaveTrait: trait)
                : NSFontManager.shared.convert(current, toHaveTrait: trait)
        }
        syncStateFromSelection()
    }

    func updateFontOnSelection(_ transform: (NSFont) -> NSFont) {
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

    func applyAttribute(_ key: NSAttributedString.Key, value: Any?) {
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

    func updateParagraphStyle(_ mutate: (NSMutableParagraphStyle) -> Void) {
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
