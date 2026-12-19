import AppKit
import SwiftUI

struct RichTextToolbar: View {
    @ObservedObject var controller: RichTextController

    @State var isShowingLinkPopover = false
    @State var linkURLText = ""
    @State var linkDisplayText = ""

    let colorPalette: [(String, Color)] = [
        ("Default", .primary),
        ("Gray", .gray),
        ("Red", .red),
        ("Orange", .orange),
        ("Green", .green),
        ("Blue", .blue),
        ("Purple", .purple)
    ]

    let highlightPalette: [(String, Color)] = [
        ("Yellow", Color.yellow.opacity(0.45)),
        ("Green", Color.green.opacity(0.32)),
        ("Cyan", Color.cyan.opacity(0.32)),
        ("Pink", Color.pink.opacity(0.30)),
        ("Orange", Color.orange.opacity(0.32))
    ]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                textStyleMenu
                ToolbarDivider()
                fontFamilyMenu
                ToolbarDivider()
                fontSizeControl
                ToolbarDivider()

                ToolbarIconButton(systemName: "bold", isActive: controller.isBold, help: "Bold") {
                    controller.toggleBold()
                }
                ToolbarIconButton(systemName: "italic", isActive: controller.isItalic, help: "Italic") {
                    controller.toggleItalic()
                }
                ToolbarIconButton(systemName: "underline", isActive: controller.isUnderline, help: "Underline") {
                    controller.toggleUnderline()
                }

                textColorMenu
                highlightColorMenu
                ToolbarDivider()

                ToolbarIconButton(systemName: "link", help: "Insert link") {
                    linkURLText = ""
                    linkDisplayText = ""
                    isShowingLinkPopover = true
                }
                .popover(isPresented: $isShowingLinkPopover, arrowEdge: .bottom) {
                    linkPopoverContent
                }

                ToolbarIconButton(systemName: "photo", help: "Insert image") {
                    controller.insertImageFromPicker()
                }

                ToolbarDivider()

                alignmentMenu
                lineSpacingMenu

                ToolbarIconButton(systemName: "checklist", help: "Checklist") {
                    controller.toggleListPrefix(.checklist)
                }
                ToolbarIconButton(systemName: "list.bullet", help: "Bulleted list") {
                    controller.toggleListPrefix(.bulleted)
                }
                ToolbarIconButton(systemName: "list.number", help: "Numbered list") {
                    controller.toggleListPrefix(.numbered)
                }

                ToolbarIconButton(systemName: "decrease.indent", help: "Decrease indent") {
                    controller.adjustIndent(by: -20)
                }
                ToolbarIconButton(systemName: "increase.indent", help: "Increase indent") {
                    controller.adjustIndent(by: 20)
                }

                ToolbarIconButton(systemName: "eraser", help: "Clear formatting") {
                    controller.clearFormatting()
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
        }
        .background(Color(nsColor: .controlBackgroundColor))
    }

    var alignmentIcon: String {
        switch controller.alignment {
        case .center: return "text.aligncenter"
        case .right: return "text.alignright"
        case .justified: return "text.justify"
        default: return "text.alignleft"
        }
    }
}
