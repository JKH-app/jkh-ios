import SwiftUI

struct SettingsView: View {
    @EnvironmentObject private var session: SessionViewModel
    @StateObject private var viewModel = SettingsViewModel()
    @State private var showLogoutAlert = false

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    profileHeader
                        .padding(.horizontal, 20)
                        .padding(.top, 12)

                    generalSection
                        .padding(.horizontal, 20)

                    securitySection
                        .padding(.horizontal, 20)

                    logoutButton
                        .padding(.horizontal, 20)
                        .padding(.top, 4)

                    Color.clear.frame(height: 20)
                }
            }
            .scrollIndicators(.hidden)
        }
        .navigationTitle("Настройки")
        .navigationBarTitleDisplayMode(.inline)
        .alert("Выйти из аккаунта?", isPresented: $showLogoutAlert) {
            Button("Отмена", role: .cancel) {}
            Button("Выйти", role: .destructive) {
                Task { await session.signOut() }
            }
        } message: {
            Text("Вы уверены, что хотите выйти?")
        }
    }

    // MARK: - Header

    private var profileHeader: some View {
        VStack(spacing: 12) {
            InitialsAvatar(name: session.user?.name ?? "?", size: 80)
                .shadow(color: AppTheme.shadow(0.12), radius: 10, x: 0, y: 4)

            VStack(spacing: 3) {
                if let user = session.user {
                    Text(user.name)
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundColor(AppTheme.textPrimary)
                    if let phone = user.phone, !phone.isEmpty {
                        Text(formatPhone(phone))
                            .font(.system(size: 13))
                            .foregroundColor(AppTheme.textSecondary)
                    } else {
                        Text(user.email)
                            .font(.system(size: 13))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }

    // MARK: - General

    private var generalSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "Общие")

            AppCard(padding: 0) {
                VStack(spacing: 0) {
                    NavigationLink {
                        ProfileView()
                    } label: {
                        linkRow(icon: "person.fill", title: "Личные данные")
                    }
                    .buttonStyle(.plain)

                    Divider().background(AppTheme.divider).padding(.leading, 50)

                    NavigationLink {
                        ApplicationView()
                    } label: {
                        linkRow(icon: "mappin.and.ellipse", title: "Мои адреса")
                    }
                    .buttonStyle(.plain)

                    Divider().background(AppTheme.divider).padding(.leading, 50)

                    NavigationLink {
                        MyApplicationsView()
                    } label: {
                        linkRow(icon: "tray.full.fill", title: "Мои заявки")
                    }
                    .buttonStyle(.plain)

                    Divider().background(AppTheme.divider).padding(.leading, 50)

                    toggleRow(icon: "bell.fill", title: "Уведомления", binding: $viewModel.notificationsEnabled)

                    Divider().background(AppTheme.divider).padding(.leading, 50)

                    toggleRow(icon: "moon.fill", title: "Тёмная тема", binding: $viewModel.isDarkMode)
                }
            }
        }
    }

    // MARK: - Security

    private var securitySection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "Безопасность")

            AppCard(padding: 0) {
                VStack(spacing: 0) {
                    NavigationLink {
                        ChangePasswordView()
                    } label: {
                        linkRow(icon: "key.fill", title: "Сменить пароль")
                    }
                    .buttonStyle(.plain)

                    Divider().background(AppTheme.divider).padding(.leading, 50)

                    linkRow(icon: "info.circle.fill", title: "О приложении")
                }
            }
        }
    }

    // MARK: - Row helpers

    private func linkRow(icon: String, title: String) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(AppTheme.accent)
                .frame(width: 22)
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(AppTheme.textPrimary)
            Spacer()
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(AppTheme.textTertiary)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 14)
        .contentShape(Rectangle())
    }

    private func toggleRow(icon: String, title: String, binding: Binding<Bool>) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(AppTheme.accent)
                .frame(width: 22)
            Text(title)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(AppTheme.textPrimary)
            Spacer()
            Toggle("", isOn: binding)
                .labelsHidden()
                .tint(AppTheme.accent)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
    }

    // MARK: - Logout

    private var logoutButton: some View {
        Button {
            Haptics.warning()
            showLogoutAlert = true
        } label: {
            HStack {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                    .font(.system(size: 14, weight: .semibold))
                Text("Выйти из аккаунта")
                    .font(.system(size: 14, weight: .semibold))
            }
            .foregroundColor(AppTheme.danger)
            .frame(maxWidth: .infinity)
            .padding(.vertical, 14)
            .background(AppTheme.danger.opacity(0.08))
            .cornerRadius(AppTheme.radiusM)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.radiusM)
                    .stroke(AppTheme.danger.opacity(0.25), lineWidth: 0.5)
            )
        }
    }

    private func formatPhone(_ phone: String) -> String {
        let cleaned = phone.replacingOccurrences(of: "[^0-9]", with: "", options: .regularExpression)
        if cleaned.count == 11 && cleaned.hasPrefix("8") {
            let index1 = cleaned.index(cleaned.startIndex, offsetBy: 1)
            let index2 = cleaned.index(cleaned.startIndex, offsetBy: 4)
            let index3 = cleaned.index(cleaned.startIndex, offsetBy: 7)
            let index4 = cleaned.index(cleaned.startIndex, offsetBy: 9)
            return "\(cleaned[cleaned.startIndex])-\(cleaned[index1..<index2])-\(cleaned[index2..<index3])-\(cleaned[index3..<index4])-\(cleaned[index4...])"
        }
        return phone
    }
}

#Preview {
    NavigationStack {
        SettingsView()
            .environmentObject(SessionViewModel())
    }
}
