import SwiftUI

struct ProfileView: View {
    @StateObject private var viewModel = ProfileViewModel()
    @StateObject private var settings = SettingsViewModel()
    @EnvironmentObject private var session: SessionViewModel
    @State private var isEditing = false
    @State private var showLogoutAlert = false
    @State private var appeared = false

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    profileHeader
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 12)

                    personalSection
                        .padding(.horizontal, 20)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 12)
                        .animation(.spring(response: 0.4, dampingFraction: 0.85).delay(0.05), value: appeared)

                    preferencesSection
                        .padding(.horizontal, 20)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 12)
                        .animation(.spring(response: 0.4, dampingFraction: 0.85).delay(0.10), value: appeared)

                    securitySection
                        .padding(.horizontal, 20)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 12)
                        .animation(.spring(response: 0.4, dampingFraction: 0.85).delay(0.15), value: appeared)

                    logoutButton
                        .padding(.horizontal, 20)
                        .padding(.top, 4)
                        .opacity(appeared ? 1 : 0)
                        .animation(.easeInOut(duration: 0.3).delay(0.2), value: appeared)

                    Color.clear.frame(height: 24)
                }
            }
            .scrollIndicators(.hidden)
        }
        .navigationBarHidden(true)
        .onAppear {
            viewModel.attach(session: session)
            viewModel.loadProfile()
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                appeared = true
            }
        }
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
        VStack(spacing: 14) {
            InitialsAvatar(name: session.user?.name ?? "?", size: 88)
                .shadow(color: AppTheme.shadow(0.15), radius: 12, x: 0, y: 6)

            VStack(spacing: 4) {
                Text(session.user?.name ?? "Гость")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(AppTheme.textPrimary)
                Text(session.user?.email ?? "")
                    .font(.system(size: 13))
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 20)
    }

    // MARK: - Personal section

    private var personalSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionTitle(title: "Личные данные")
                Spacer()
                Button {
                    if isEditing {
                        Task {
                            await viewModel.updateProfile()
                            if viewModel.errorMessage == nil {
                                Haptics.success()
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                    isEditing = false
                                }
                            }
                        }
                    } else {
                        Haptics.light()
                        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                            isEditing = true
                        }
                    }
                } label: {
                    Text(isEditing ? "Сохранить" : "Изменить")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .background(AppTheme.accentGradient)
                        .cornerRadius(AppTheme.radiusS)
                }
            }

            AppCard(padding: 0) {
                VStack(spacing: 0) {
                    fieldRow(icon: "person", label: "Имя", text: $viewModel.name, editable: true, keyboard: .default)
                    Divider().background(AppTheme.divider).padding(.leading, 50)
                    fieldRow(icon: "envelope", label: "Email", text: $viewModel.email, editable: false, keyboard: .emailAddress)
                    Divider().background(AppTheme.divider).padding(.leading, 50)
                    fieldRow(icon: "phone", label: "Телефон", text: $viewModel.phone, editable: true, keyboard: .phonePad)
                }
            }

            if let errorMessage = viewModel.errorMessage {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.circle.fill")
                        .font(.system(size: 12))
                    Text(errorMessage)
                        .font(.system(size: 12))
                }
                .foregroundColor(AppTheme.danger)
                .padding(.horizontal, 4)
            }
        }
    }

    private func fieldRow(icon: String, label: String, text: Binding<String>, editable: Bool, keyboard: UIKeyboardType) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(AppTheme.textSecondary)
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 10, weight: .bold))
                    .foregroundColor(AppTheme.textSecondary)
                    .tracking(0.8)
                    .textCase(.uppercase)

                if isEditing && editable {
                    TextField("", text: text)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(AppTheme.textPrimary)
                        .tint(AppTheme.accent)
                        .keyboardType(keyboard)
                } else {
                    Text(text.wrappedValue.isEmpty ? "Не указано" : text.wrappedValue)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(text.wrappedValue.isEmpty ? AppTheme.textTertiary : AppTheme.textPrimary)
                }
            }
            Spacer()
            if !editable {
                Image(systemName: "lock.fill")
                    .font(.system(size: 11))
                    .foregroundColor(AppTheme.textTertiary)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    // MARK: - Preferences

    private var preferencesSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "Настройки")

            AppCard(padding: 0) {
                VStack(spacing: 0) {
                    toggleRow(
                        icon: "bell.fill",
                        title: "Уведомления",
                        subtitle: "Push и события",
                        binding: $viewModel.notificationsEnabled
                    )
                    Divider().background(AppTheme.divider).padding(.leading, 50)
                    toggleRow(
                        icon: "moon.fill",
                        title: "Тёмная тема",
                        subtitle: "Только в системных меню",
                        binding: $settings.isDarkMode
                    )
                }
            }
        }
    }

    private func toggleRow(icon: String, title: String, subtitle: String, binding: Binding<Bool>) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon)
                .font(.system(size: 14, weight: .medium))
                .foregroundColor(AppTheme.accent)
                .frame(width: 22)

            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 14, weight: .medium))
                    .foregroundColor(AppTheme.textPrimary)
                Text(subtitle)
                    .font(.system(size: 11))
                    .foregroundColor(AppTheme.textSecondary)
            }
            Spacer()
            Toggle("", isOn: binding)
                .labelsHidden()
                .tint(AppTheme.accent)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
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
                    NavigationLink {
                        MyApplicationsView()
                    } label: {
                        linkRow(icon: "tray.full.fill", title: "Мои заявки")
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
                    linkRow(icon: "info.circle.fill", title: "О приложении")
                }
            }
        }
    }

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
}

#Preview {
    NavigationStack {
        ProfileView()
            .environmentObject(SessionViewModel())
    }
}
