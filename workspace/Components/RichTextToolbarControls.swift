import AppKit
import SwiftUI

extension RichTextToolbar {
    var textStyleMenu: some View {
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
    }

    var fontFamilyMenu: some View {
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
    }

    var fontSizeControl: some View {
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
    }

    var textColorMenu: some View {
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
    }

    var highlightColorMenu: some View {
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
    }

    var alignmentMenu: some View {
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
    }

    var lineSpacingMenu: some View {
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
    }

    var linkPopoverContent: some View {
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
}

struct ToolbarDivider: View {
    var body: some View {
        Divider()
            .frame(height: 16)
            .padding(.horizontal, 3)
    }
}

struct ToolbarIconButton: View {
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
