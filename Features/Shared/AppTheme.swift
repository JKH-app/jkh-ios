import SwiftUI

enum AppTheme {
    // Палитра: Light Beige + Navy (премиум, банковский стиль)
    static let accent = Color(red: 0.10, green: 0.17, blue: 0.29)       // #1A2B4A navy
    static let accentLight = Color(red: 0.18, green: 0.29, blue: 0.48)  // #2E4A7B steel blue
    static let bg = Color(red: 0.96, green: 0.94, blue: 0.89)           // #F5EFE3 cream
    static let card = Color.white                                        // приподнятые карточки
    static let cardMuted = Color(red: 0.93, green: 0.89, blue: 0.82)    // #ECE2D0 light beige
    static let cardBorder = Color(red: 0.83, green: 0.77, blue: 0.66)   // #D4C5A8 warm line
    static let divider = Color(red: 0.83, green: 0.77, blue: 0.66).opacity(0.4)
    static let textPrimary = Color(red: 0.12, green: 0.16, blue: 0.22)  // #1F2937 graphite
    static let textSecondary = Color(red: 0.42, green: 0.36, blue: 0.27) // #6B5D45 warm gray
    static let textTertiary = Color(red: 0.55, green: 0.50, blue: 0.42)
    static let success = Color(red: 0.20, green: 0.55, blue: 0.38)
    static let warning = Color(red: 0.78, green: 0.55, blue: 0.15)
    static let danger = Color(red: 0.72, green: 0.22, blue: 0.22)

    // Градиенты (только для hero/primary)
    static let accentGradient = LinearGradient(
        colors: [Color(red: 0.10, green: 0.17, blue: 0.29), Color(red: 0.18, green: 0.29, blue: 0.48)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )
    static let heroGradient = LinearGradient(
        colors: [Color(red: 0.10, green: 0.17, blue: 0.29), Color(red: 0.06, green: 0.11, blue: 0.20)],
        startPoint: .topLeading, endPoint: .bottomTrailing
    )

    // Радиусы (строгие, меньше)
    static let radiusS: CGFloat = 8
    static let radiusM: CGFloat = 12
    static let radiusL: CGFloat = 16

    // Тёплая тень (под бежевый фон)
    static func shadow(_ opacity: Double = 0.06) -> Color {
        Color(red: 0.42, green: 0.36, blue: 0.27).opacity(opacity)
    }
}

// MARK: - Helpers

extension String {
    var initials: String {
        let parts = self
            .split(separator: " ")
            .prefix(2)
            .compactMap { $0.first.map { String($0).uppercased() } }
        return parts.joined()
    }
}

// MARK: - Card

struct AppCard<Content: View>: View {
    let content: () -> Content
    var padding: CGFloat = 16

    init(padding: CGFloat = 16, @ViewBuilder content: @escaping () -> Content) {
        self.padding = padding
        self.content = content
    }

    var body: some View {
        content()
            .padding(padding)
            .background(AppTheme.card)
            .cornerRadius(AppTheme.radiusM)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.radiusM)
                    .stroke(AppTheme.cardBorder.opacity(0.5), lineWidth: 0.5)
            )
            .shadow(color: AppTheme.shadow(0.05), radius: 6, x: 0, y: 2)
    }
}

// MARK: - Badge

struct AppBadge: View {
    let text: String
    let color: Color
    var bg: Color? = nil

    var body: some View {
        Text(text)
            .font(.system(size: 11, weight: .semibold))
            .foregroundColor(color)
            .padding(.horizontal, 10)
            .padding(.vertical, 4)
            .background(bg ?? color.opacity(0.12))
            .cornerRadius(6)
    }
}

// MARK: - Button

struct AppButton: View {
    let title: String
    let isLoading: Bool
    let action: () -> Void
    var style: AppButtonStyle = .primary

    enum AppButtonStyle { case primary, secondary, ghost }

    init(title: String, isLoading: Bool = false, style: AppButtonStyle = .primary, action: @escaping () -> Void) {
        self.title = title
        self.isLoading = isLoading
        self.style = style
        self.action = action
    }

    var body: some View {
        Button(action: action) {
            Group {
                if isLoading {
                    ProgressView().tint(style == .primary ? .white : AppTheme.accent)
                } else {
                    Text(title).font(.system(size: 15, weight: .semibold))
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .foregroundColor(style == .primary ? .white : AppTheme.accent)
            .background(background)
            .cornerRadius(AppTheme.radiusM)
            .overlay(
                style == .ghost
                    ? RoundedRectangle(cornerRadius: AppTheme.radiusM)
                        .stroke(AppTheme.accent.opacity(0.5), lineWidth: 1)
                    : nil
            )
        }
        .disabled(isLoading)
    }

    @ViewBuilder
    private var background: some View {
        switch style {
        case .primary: AppTheme.accentGradient
        case .secondary: AppTheme.cardMuted
        case .ghost: Color.clear
        }
    }
}

// MARK: - Аватар с инициалами

struct InitialsAvatar: View {
    let name: String
    var size: CGFloat = 44
    var gradient: LinearGradient = AppTheme.accentGradient

    var body: some View {
        ZStack {
            Circle().fill(gradient)
            Text(name.initials)
                .font(.system(size: size * 0.38, weight: .semibold))
                .foregroundColor(.white)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Иконка в круге

struct AccentIconBubble: View {
    let systemName: String
    var size: CGFloat = 42
    var iconSize: CGFloat = 17
    var color: Color = AppTheme.accent

    var body: some View {
        ZStack {
            Circle().fill(color.opacity(0.10))
            Image(systemName: systemName)
                .font(.system(size: iconSize, weight: .semibold))
                .foregroundColor(color)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Пустое состояние

struct EmptyStateView: View {
    let icon: String
    let title: String
    var subtitle: String? = nil

    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().fill(AppTheme.accent.opacity(0.08))
                    .frame(width: 88, height: 88)
                Image(systemName: icon)
                    .font(.system(size: 34, weight: .light))
                    .foregroundColor(AppTheme.accent)
            }
            Text(title)
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(AppTheme.textPrimary)
            if let subtitle = subtitle {
                Text(subtitle)
                    .font(.system(size: 13))
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

// MARK: - Сегментированные табы (in-page)

struct SegmentedTabs<Tab: Hashable>: View {
    @Binding var selection: Tab
    let tabs: [SegmentedTab<Tab>]

    var body: some View {
        HStack(spacing: 4) {
            ForEach(tabs, id: \.value) { tab in
                Button {
                    withAnimation(.easeInOut(duration: 0.18)) {
                        selection = tab.value
                    }
                    Haptics.light()
                } label: {
                    HStack(spacing: 5) {
                        Text(tab.label)
                            .font(.system(size: 13, weight: selection == tab.value ? .semibold : .medium))
                        if let count = tab.count, count > 0 {
                            Text("\(count)")
                                .font(.system(size: 11, weight: .semibold))
                                .foregroundColor(selection == tab.value ? .white.opacity(0.9) : AppTheme.textSecondary)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 1)
                                .background(
                                    selection == tab.value
                                        ? Color.white.opacity(0.18)
                                        : AppTheme.cardBorder.opacity(0.4)
                                )
                                .cornerRadius(6)
                        }
                    }
                    .foregroundColor(selection == tab.value ? .white : AppTheme.textSecondary)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 9)
                    .background(
                        selection == tab.value
                            ? AnyView(AppTheme.accentGradient.cornerRadius(AppTheme.radiusS))
                            : AnyView(Color.clear)
                    )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(4)
        .background(AppTheme.cardMuted)
        .cornerRadius(AppTheme.radiusS + 4)
    }
}

struct SegmentedTab<Tab: Hashable> {
    let value: Tab
    let label: String
    var count: Int? = nil
}

// MARK: - Section header

struct SectionTitle: View {
    let title: String
    var action: (() -> Void)? = nil
    var actionTitle: String = "Все"

    var body: some View {
        HStack {
            Text(title)
                .font(.system(size: 15, weight: .semibold))
                .foregroundColor(AppTheme.textPrimary)
                .textCase(.uppercase)
                .tracking(0.6)
            Spacer()
            if let action = action {
                Button(action: action) {
                    HStack(spacing: 3) {
                        Text(actionTitle)
                            .font(.system(size: 12, weight: .medium))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundColor(AppTheme.accent)
                }
            }
        }
    }
}
