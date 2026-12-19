import AppKit
import SwiftUI

struct RichTextEditorView: NSViewRepresentable {
    @Binding var attributedText: NSAttributedString
    let controller: RichTextController

    func makeCoordinator() -> Coordinator {
        Coordinator(self)
    }

    func makeNSView(context: Context) -> NSScrollView {
        let scrollView = NSScrollView()
        scrollView.hasVerticalScroller = true
        scrollView.hasHorizontalScroller = false
        scrollView.borderType = .noBorder
        scrollView.drawsBackground = true
        scrollView.backgroundColor = .textBackgroundColor

        let textView = NSTextView()
        textView.delegate = context.coordinator
        textView.isRichText = true
        textView.allowsUndo = true
        textView.importsGraphics = true
        textView.isAutomaticQuoteSubstitutionEnabled = false
        textView.isAutomaticDashSubstitutionEnabled = false
        textView.usesFindPanel = true
        textView.textContainerInset = NSSize(width: 10, height: 10)
        textView.autoresizingMask = [.width]
        textView.minSize = NSSize(width: 0, height: 0)
        textView.maxSize = NSSize(width: CGFloat.greatestFiniteMagnitude, height: CGFloat.greatestFiniteMagnitude)
        textView.isVerticallyResizable = true
        textView.isHorizontallyResizable = false
        textView.textContainer?.containerSize = NSSize(width: scrollView.contentSize.width, height: CGFloat.greatestFiniteMagnitude)
        textView.textContainer?.widthTracksTextView = true

        let defaultFont = NSFont(name: "Arial", size: 13) ?? NSFont.systemFont(ofSize: 13)
        textView.typingAttributes = [
            .font: defaultFont,
            .foregroundColor: NSColor.labelColor
        ]

        if attributedText.length > 0 {
            context.coordinator.isUpdatingFromSwiftUI = true
            textView.textStorage?.setAttributedString(attributedText)
            context.coordinator.isUpdatingFromSwiftUI = false
        }

        scrollView.documentView = textView
        controller.textView = textView

        DispatchQueue.main.async {
            controller.syncStateFromSelection()
        }

        return scrollView
    }

    func updateNSView(_ scrollView: NSScrollView, context: Context) {
        guard let textView = scrollView.documentView as? NSTextView else { return }
        if controller.textView !== textView {
            controller.textView = textView
        }
        if !context.coordinator.isEditingFromUI,
           let storage = textView.textStorage,
           !storage.isEqual(to: attributedText) {
            context.coordinator.isUpdatingFromSwiftUI = true
            storage.setAttributedString(attributedText)
            context.coordinator.isUpdatingFromSwiftUI = false
        }
    }

    final class Coordinator: NSObject, NSTextViewDelegate {
        var parent: RichTextEditorView
        var isEditingFromUI = false
        var isUpdatingFromSwiftUI = false

        init(_ parent: RichTextEditorView) {
            self.parent = parent
        }

        func textDidChange(_ notification: Notification) {
            guard !isUpdatingFromSwiftUI,
                  let textView = notification.object as? NSTextView,
                  let storage = textView.textStorage else { return }
            isEditingFromUI = true
            parent.attributedText = NSAttributedString(attributedString: storage)
            isEditingFromUI = false

            DispatchQueue.main.async { [controller = parent.controller] in
                controller.syncStateFromSelection()
            }
        }

        func textViewDidChangeSelection(_ notification: Notification) {
            guard !isUpdatingFromSwiftUI else { return }
            DispatchQueue.main.async { [controller = parent.controller] in
                controller.syncStateFromSelection()
            }
        }
    }
}
