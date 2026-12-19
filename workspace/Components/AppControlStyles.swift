import SwiftUI

enum AppControlMetrics {
    static let controlHeight: CGFloat = 36
    static let formHeight: CGFloat = controlHeight
    static let headerHeight: CGFloat = controlHeight
    static let toolbarHeight: CGFloat = 30
    static let cornerRadius: CGFloat = 8
    static let horizontalPadding: CGFloat = 12
}

// MARK: - Input Fields & Date Pickers

struct AppInputFieldModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .textFieldStyle(.plain)
            .font(.subheadline)
            .padding(.horizontal, AppControlMetrics.horizontalPadding)
            .frame(height: AppControlMetrics.controlHeight)
            .background(
                Color(nsColor: .textBackgroundColor),
                in: RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius)
                    .strokeBorder(.secondary.opacity(0.28), lineWidth: 1)
            )
    }
}

struct AppDateBoxModifier: ViewModifier {
    func body(content: Content) -> some View {
        content
            .controlSize(.regular)
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, AppControlMetrics.horizontalPadding)
            .frame(height: AppControlMetrics.controlHeight)
            .background(
                Color(nsColor: .controlBackgroundColor),
                in: RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius)
                    .strokeBorder(.secondary.opacity(0.28), lineWidth: 1)
            )
    }
}

extension View {
    func appInputFieldStyle() -> some View {
        modifier(AppInputFieldModifier())
    }

    func appDateBoxStyle() -> some View {
        modifier(AppDateBoxModifier())
    }
}

// MARK: - Unified Select Dropdown

struct AppSelectMenu<Option: Hashable, LabelContent: View>: View {
    @Binding var selection: Option
    let options: [Option]
    var fillWidth: Bool = true
    @ViewBuilder let optionLabel: (Option) -> LabelContent

    @State private var isExpanded = false

    var body: some View {
        Button {
            isExpanded.toggle()
        } label: {
            HStack(spacing: 8) {
                optionLabel(selection)
                    .lineLimit(1)

                if fillWidth {
                    Spacer(minLength: 8)
                }

                Image(systemName: "chevron.up.chevron.down")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(.secondary)
            }
        }
        .buttonStyle(AppSecondaryButtonStyle(horizontalPadding: AppControlMetrics.horizontalPadding, fillWidth: fillWidth))
        .popover(isPresented: $isExpanded, arrowEdge: .bottom) {
            VStack(alignment: .leading, spacing: 2) {
                ForEach(options, id: \.self) { option in
                    AppPopoverOptionRow(isSelected: selection == option) {
                        selection = option
                        isExpanded = false
                    } label: {
                        optionLabel(option)
                    }
                }
            }
            .padding(6)
        }
    }
}

struct AppPopoverOptionRow<LabelContent: View>: View {
    let isSelected: Bool
    var minWidth: CGFloat = 170
    let action: () -> Void
    @ViewBuilder let label: LabelContent

    var body: some View {
        Button(action: action) {
            HStack(spacing: 8) {
                label
                    .font(.subheadline.weight(isSelected ? .semibold : .regular))
                    .foregroundStyle(.primary)
                    .lineLimit(1)

                Spacer(minLength: 12)

                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Color.accentColor)
                }
            }
            .padding(.horizontal, 10)
            .frame(minWidth: minWidth, minHeight: 32, alignment: .leading)
            .background(
                isSelected ? Color.accentColor.opacity(0.10) : Color.clear,
                in: RoundedRectangle(cornerRadius: 6)
            )
            .contentShape(RoundedRectangle(cornerRadius: 6))
        }
        .buttonStyle(.plain)
    }
}

// MARK: - Buttons

struct AppPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    var height: CGFloat = AppControlMetrics.controlHeight
    var horizontalPadding: CGFloat = AppControlMetrics.horizontalPadding + 2
    var fillWidth: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .foregroundStyle(.white)
            .padding(.horizontal, horizontalPadding)
            .frame(maxWidth: fillWidth ? .infinity : nil, minHeight: height, maxHeight: height)
            .background(
                Color(red: 0.04, green: 0.35, blue: 0.80)
                    .opacity(isEnabled ? (configuration.isPressed ? 0.82 : 1.0) : 0.45),
                in: RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius)
            )
            .contentShape(RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius))
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct AppSecondaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    var height: CGFloat = AppControlMetrics.controlHeight
    var horizontalPadding: CGFloat = AppControlMetrics.horizontalPadding + 2
    var fillWidth: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.medium))
            .foregroundStyle(Color.primary.opacity(isEnabled ? 1.0 : 0.45))
            .padding(.horizontal, horizontalPadding)
            .frame(maxWidth: fillWidth ? .infinity : nil, minHeight: height, maxHeight: height)
            .background(
                Color(nsColor: .controlBackgroundColor)
                    .opacity(configuration.isPressed ? 0.7 : 1.0),
                in: RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius)
                    .strokeBorder(.secondary.opacity(isEnabled ? 0.28 : 0.15), lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius))
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}

struct AppDestructiveButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    var height: CGFloat = AppControlMetrics.controlHeight
    var horizontalPadding: CGFloat = AppControlMetrics.horizontalPadding + 2
    var fillWidth: Bool = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.medium))
            .foregroundStyle(Color.red.opacity(isEnabled ? 1.0 : 0.45))
            .padding(.horizontal, horizontalPadding)
            .frame(maxWidth: fillWidth ? .infinity : nil, minHeight: height, maxHeight: height)
            .background(
                Color.red.opacity(configuration.isPressed ? 0.20 : 0.10),
                in: RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius)
            )
            .overlay(
                RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius)
                    .strokeBorder(Color.red.opacity(0.28), lineWidth: 1)
            )
            .contentShape(RoundedRectangle(cornerRadius: AppControlMetrics.cornerRadius))
            .animation(.easeOut(duration: 0.1), value: configuration.isPressed)
    }
}
