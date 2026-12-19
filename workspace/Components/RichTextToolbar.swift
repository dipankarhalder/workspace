import AppKit
import SwiftUI

struct RichTextToolbar: View {
    @ObservedObject var controller: RichTextController

    @State private var isShowingLinkPopover = false
    @State private var linkURLText = ""
    @State private var linkDisplayText = ""

    private let colorPalette: [(String, Color)] = [
        ("Default", .primary),
        ("Gray", .gray),
        ("Red", .red),
        ("Orange", .orange),
        ("Green", .green),
        ("Blue", .blue),
        ("Purple", .purple)
    ]

    private let highlightPalette: [(String, Color)] = [
        ("Yellow", Color.yellow.opacity(0.45)),
        ("Green", Color.green.opacity(0.32)),
        ("Cyan", Color.cyan.opacity(0.32)),
        ("Pink", Color.pink.opacity(0.30)),
        ("Orange", Color.orange.opacity(0.32))
    ]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 4) {
                // Text style ("Normal text")
                Menu {
                    ForEach(RichTextStyle.allCases) { style in
                        Button {
                            controller.applyStyle(style)
                        } label: {
                            if controller.textStyle == style {
                                Label(style.rawValue, systemImage: "checkmark")
                            } else {
                                Text(style.rawValue)
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(controller.textStyle.rawValue)
                            .font(.system(size: 12))
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9))
                    }
                    .padding(.horizontal, 8)
                    .frame(minHeight: AppControlMetrics.toolbarHeight)
                    .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help("Text style")

                ToolbarDivider()

                // Font family ("Arial")
                Menu {
                    ForEach(RichTextController.availableFonts, id: \.self) { family in
                        Button {
                            controller.applyFontFamily(family)
                        } label: {
                            if controller.fontFamily == family {
                                Label(family, systemImage: "checkmark")
                            } else {
                                Text(family)
                            }
                        }
                    }
                } label: {
                    HStack(spacing: 4) {
                        Text(controller.fontFamily)
                            .font(.system(size: 12))
                            .lineLimit(1)
                        Image(systemName: "chevron.down")
                            .font(.system(size: 9))
                    }
                    .padding(.horizontal, 8)
                    .frame(minHeight: AppControlMetrics.toolbarHeight)
                    .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help("Font")

                ToolbarDivider()

                // Font size (- 13 +)
                HStack(spacing: 2) {
                    ToolbarIconButton(systemName: "minus", help: "Decrease font size") {
                        controller.changeFontSize(by: -1)
                    }

                    Text("\(Int(controller.fontSize))")
                        .font(.system(size: 11, weight: .medium).monospacedDigit())
                        .frame(minWidth: 24)
                        .padding(.vertical, 2)
                        .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 4))
                        .overlay(
                            RoundedRectangle(cornerRadius: 4)
                                .strokeBorder(.secondary.opacity(0.35), lineWidth: 1)
                        )

                    ToolbarIconButton(systemName: "plus", help: "Increase font size") {
                        controller.changeFontSize(by: 1)
                    }
                }

                ToolbarDivider()

                // Bold, Italic, Underline
                ToolbarIconButton(systemName: "bold", isActive: controller.isBold, help: "Bold") {
                    controller.toggleBold()
                }
                ToolbarIconButton(systemName: "italic", isActive: controller.isItalic, help: "Italic") {
                    controller.toggleItalic()
                }
                ToolbarIconButton(systemName: "underline", isActive: controller.isUnderline, help: "Underline") {
                    controller.toggleUnderline()
                }

                // Text color
                Menu {
                    ForEach(colorPalette, id: \.0) { name, color in
                        Button {
                            controller.applyTextColor(color)
                        } label: {
                            Label(name, systemImage: "circle")
                        }
                    }
                } label: {
                    VStack(spacing: 1) {
                        Text("A")
                            .font(.system(size: 12, weight: .semibold))
                        Rectangle()
                            .fill(controller.textColor)
                            .frame(width: 13, height: 2.5)
                    }
                    .frame(width: 28, height: AppControlMetrics.toolbarHeight)
                    .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help("Text color")

                // Highlight color
                Menu {
                    Button("None") {
                        controller.applyHighlightColor(nil)
                    }
                    Divider()
                    ForEach(highlightPalette, id: \.0) { name, color in
                        Button(name) {
                            controller.applyHighlightColor(color)
                        }
                    }
                } label: {
                    Image(systemName: "highlighter")
                        .font(.system(size: 12))
                        .frame(width: 28, height: AppControlMetrics.toolbarHeight)
                        .background(
                            controller.highlightColor == .clear ? Color.clear : controller.highlightColor,
                            in: RoundedRectangle(cornerRadius: 4)
                        )
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help("Highlight color")

                ToolbarDivider()

                // Insert Link
                ToolbarIconButton(systemName: "link", help: "Insert link") {
                    linkURLText = ""
                    linkDisplayText = ""
                    isShowingLinkPopover = true
                }
                .popover(isPresented: $isShowingLinkPopover, arrowEdge: .bottom) {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Insert Link")
                            .font(.headline)
                        TextField("https://example.com", text: $linkURLText)
                            .appInputFieldStyle()
                            .frame(width: 260)
                        TextField("Display text (optional)", text: $linkDisplayText)
                            .appInputFieldStyle()
                            .frame(width: 260)
                        HStack {
                            Spacer()
                            Button("Cancel") {
                                isShowingLinkPopover = false
                            }
                            .buttonStyle(AppSecondaryButtonStyle())
                            Button("Apply") {
                                controller.insertLink(urlString: linkURLText, displayText: linkDisplayText)
                                isShowingLinkPopover = false
                            }
                            .buttonStyle(AppPrimaryButtonStyle())
                            .disabled(linkURLText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                        }
                    }
                    .padding(14)
                }

                // Insert Image
                ToolbarIconButton(systemName: "photo", help: "Insert image") {
                    controller.insertImageFromPicker()
                }

                ToolbarDivider()

                // Alignment
                Menu {
                    Button {
                        controller.setAlignment(.left)
                    } label: {
                        Label("Left", systemImage: "text.alignleft")
                    }
                    Button {
                        controller.setAlignment(.center)
                    } label: {
                        Label("Center", systemImage: "text.aligncenter")
                    }
                    Button {
                        controller.setAlignment(.right)
                    } label: {
                        Label("Right", systemImage: "text.alignright")
                    }
                    Button {
                        controller.setAlignment(.justified)
                    } label: {
                        Label("Justify", systemImage: "text.justify")
                    }
                } label: {
                    Image(systemName: alignmentIcon)
                        .font(.system(size: 12))
                        .frame(width: 28, height: AppControlMetrics.toolbarHeight)
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help("Align")

                // Line spacing
                Menu {
                    ForEach([1.0, 1.15, 1.5, 2.0], id: \.self) { spacing in
                        Button {
                            controller.setLineSpacing(spacing)
                        } label: {
                            if abs(controller.lineSpacingMultiple - spacing) < 0.05 {
                                Label(String(format: "%.2g", spacing), systemImage: "checkmark")
                            } else {
                                Text(String(format: "%.2g", spacing))
                            }
                        }
                    }
                } label: {
                    Image(systemName: "arrow.up.and.down.text.horizontal")
                        .font(.system(size: 12))
                        .frame(width: 28, height: AppControlMetrics.toolbarHeight)
                        .contentShape(Rectangle())
                }
                .menuStyle(.borderlessButton)
                .menuIndicator(.hidden)
                .fixedSize()
                .help("Line spacing")

                // Lists
                ToolbarIconButton(systemName: "checklist", help: "Checklist") {
                    controller.toggleListPrefix(.checklist)
                }
                ToolbarIconButton(systemName: "list.bullet", help: "Bulleted list") {
                    controller.toggleListPrefix(.bulleted)
                }
                ToolbarIconButton(systemName: "list.number", help: "Numbered list") {
                    controller.toggleListPrefix(.numbered)
                }

                // Indent
                ToolbarIconButton(systemName: "decrease.indent", help: "Decrease indent") {
                    controller.adjustIndent(by: -20)
                }
                ToolbarIconButton(systemName: "increase.indent", help: "Increase indent") {
                    controller.adjustIndent(by: 20)
                }

                // Clear formatting
                ToolbarIconButton(systemName: "eraser", help: "Clear formatting") {
                    controller.clearFormatting()
                }
            }
            .padding(.horizontal, 8)
            .padding(.vertical, 5)
        }
        .background(Color(nsColor: .controlBackgroundColor))
    }

    private var alignmentIcon: String {
        switch controller.alignment {
        case .center: return "text.aligncenter"
        case .right: return "text.alignright"
        case .justified: return "text.justify"
        default: return "text.alignleft"
        }
    }
}

private struct ToolbarDivider: View {
    var body: some View {
        Divider()
            .frame(height: 16)
            .padding(.horizontal, 3)
    }
}

private struct ToolbarIconButton: View {
    let systemName: String
    var isActive: Bool = false
    let help: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.system(size: 12, weight: isActive ? .bold : .regular))
                .foregroundStyle(isActive ? Color.accentColor : Color.primary)
                .frame(width: 28, height: AppControlMetrics.toolbarHeight)
                .background(
                    isActive ? Color.accentColor.opacity(0.16) : Color.clear,
                    in: RoundedRectangle(cornerRadius: 4)
                )
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(help)
    }
}
