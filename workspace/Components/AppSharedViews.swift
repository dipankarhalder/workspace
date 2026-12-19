import AppKit
import SwiftUI

/// Labeled form field wrapper used across auth, sheets, and inspectors.
struct AppFormField<Content: View>: View {
    let label: String
    var spacing: CGFloat = 5
    @ViewBuilder let content: Content

    init(_ label: String, spacing: CGFloat = 5, @ViewBuilder content: () -> Content) {
        self.label = label
        self.spacing = spacing
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: spacing) {
            Text(label)
                .font(.caption.weight(.semibold))
                .foregroundStyle(.secondary)
            content
        }
    }
}

/// Standard dismiss / close icon button used in modal sheets and side drawers.
struct AppCloseButton: View {
    var helpText: String = "Close"
    var hasCancelShortcut: Bool = false
    let action: () -> Void

    var body: some View {
        if hasCancelShortcut {
            baseButton
                .keyboardShortcut(.cancelAction)
        } else {
            baseButton
        }
    }

    private var baseButton: some View {
        Button(action: action) {
            Image(systemName: "xmark.circle")
                .font(.title3)
                .foregroundStyle(.secondary)
        }
        .buttonStyle(.plain)
        .help(helpText)
    }
}

/// Standard top bar container with system bar material and bottom divider.
struct AppTopBar<Content: View>: View {
    var horizontalPadding: CGFloat = 16
    var verticalPadding: CGFloat = 10
    @ViewBuilder let content: Content

    init(
        horizontalPadding: CGFloat = 16,
        verticalPadding: CGFloat = 10,
        @ViewBuilder content: () -> Content
    ) {
        self.horizontalPadding = horizontalPadding
        self.verticalPadding = verticalPadding
        self.content = content()
    }

    var body: some View {
        HStack(spacing: 12) {
            content
        }
        .padding(.horizontal, horizontalPadding)
        .padding(.vertical, verticalPadding)
        .background(.bar)
        .overlay(alignment: .bottom) {
            Divider()
        }
    }
}

/// Reusable right-side drawer shell with uppercase header, close button, and left separator.
struct AppSideDrawer<HeaderAccessory: View, Content: View>: View {
    let title: String
    var width: CGFloat = 400
    var padding: CGFloat = 18
    var closeHelp: String = "Close"
    var hasCancelShortcut: Bool = false
    let onClose: () -> Void
    @ViewBuilder let headerAccessory: HeaderAccessory
    @ViewBuilder let content: Content

    init(
        title: String,
        width: CGFloat = 400,
        padding: CGFloat = 18,
        closeHelp: String = "Close",
        hasCancelShortcut: Bool = false,
        onClose: @escaping () -> Void,
        @ViewBuilder headerAccessory: () -> HeaderAccessory = { EmptyView() },
        @ViewBuilder content: () -> Content
    ) {
        self.title = title
        self.width = width
        self.padding = padding
        self.closeHelp = closeHelp
        self.hasCancelShortcut = hasCancelShortcut
        self.onClose = onClose
        self.headerAccessory = headerAccessory()
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                Text(title)
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.secondary)
                    .textCase(.uppercase)

                Spacer()

                headerAccessory

                AppCloseButton(helpText: closeHelp, hasCancelShortcut: hasCancelShortcut, action: onClose)
            }

            Divider()

            content
        }
        .padding(padding)
        .frame(width: width)
        .frame(maxHeight: .infinity, alignment: .top)
        .background(Color(nsColor: .windowBackgroundColor))
        .overlay(alignment: .leading) {
            Rectangle()
                .fill(Color(nsColor: .separatorColor))
                .frame(width: 1)
        }
    }
}

/// Reusable rich-text description editor box with formatting toolbar and bordered NSTextView.
struct AppRichTextEditorBox: View {
    @Binding var attributedText: NSAttributedString
    var minHeight: CGFloat? = nil
    var fixedHeight: CGFloat? = nil

    @StateObject private var controller = RichTextController()

    var body: some View {
        VStack(spacing: 0) {
            RichTextToolbar(controller: controller)
            Divider()
            RichTextEditorView(
                attributedText: $attributedText,
                controller: controller
            )
            .frame(
                minHeight: minHeight,
                maxHeight: fixedHeight == nil ? .infinity : nil
            )
            .frame(height: fixedHeight)
        }
        .clipShape(RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius))
        .overlay(
            RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius)
                .strokeBorder(.secondary.opacity(0.28), lineWidth: 1)
        )
    }
}

/// Theme-colored initial avatar square for a project.
struct ProjectAvatarBadge: View {
    let project: Project
    var size: CGFloat = 32
    var cornerRadius: CGFloat = 6
    var font: Font = .headline.bold()

    var body: some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .fill(project.theme.color)
            .frame(width: size, height: size)
            .overlay {
                Text(String(project.name.prefix(1)).uppercased())
                    .font(font)
                    .foregroundStyle(.white)
            }
    }
}

/// Flat rounded card surface with hover border highlight (no drop shadow).
struct AppInteractiveCardModifier: ViewModifier {
    let accentColor: Color
    let isHovered: Bool
    var cornerRadius: CGFloat = 10

    func body(content: Content) -> some View {
        content
            .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: cornerRadius))
            .overlay(
                RoundedRectangle(cornerRadius: cornerRadius)
                    .strokeBorder(
                        isHovered ? accentColor.opacity(0.6) : Color.secondary.opacity(0.18),
                        lineWidth: isHovered ? 1.4 : 0.9
                    )
            )
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius))
    }
}

extension View {
    func appInteractiveCard(accentColor: Color, isHovered: Bool, cornerRadius: CGFloat = 10) -> some View {
        modifier(AppInteractiveCardModifier(accentColor: accentColor, isHovered: isHovered, cornerRadius: cornerRadius))
    }
}

/// Reusable icon + title row for FlowNodeKind buttons in toolboxes and quick-add menus.
struct FlowNodeKindRow: View {
    let kind: FlowNodeKind
    var iconSize: CGFloat = 13.5
    var horizontalPadding: CGFloat = 8
    var height: CGFloat = 32
    var isHovered: Bool = false

    var body: some View {
        HStack(spacing: 8) {
            Image(systemName: kind.systemImage)
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundStyle(kind.accentColor)
                .frame(width: 18, height: 18)

            Text(kind.displayName)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(.primary)
                .lineLimit(1)

            Spacer(minLength: 0)
        }
        .padding(.horizontal, horizontalPadding)
        .frame(height: height)
        .background(
            isHovered ? Color.secondary.opacity(0.10) : Color.clear,
            in: RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius)
        )
        .contentShape(RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius))
    }
}
