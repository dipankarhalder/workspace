import AppKit
import Combine
import SwiftUI
import UniformTypeIdentifiers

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
}
