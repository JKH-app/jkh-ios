import SwiftUI

struct ChangePasswordView: View {
    @StateObject private var viewModel = ChangePasswordViewModel()
    @EnvironmentObject private var session: SessionViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var showOld = false
    @State private var showNew = false
    @State private var showConfirm = false

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    VStack(spacing: 14) {
                        ZStack {
                            Circle().fill(AppTheme.accent.opacity(0.10))
                                .frame(width: 80, height: 80)
                            Image(systemName: "key.fill")
                                .font(.system(size: 30))
                                .foregroundColor(AppTheme.accent)
                        }

                        VStack(spacing: 4) {
                            Text("Смена пароля")
                                .font(.system(size: 18, weight: .bold))
                                .foregroundColor(AppTheme.textPrimary)
                            Text("Используйте надёжный пароль из 8 символов и более")
                                .font(.system(size: 12))
                                .foregroundColor(AppTheme.textSecondary)
                                .multilineTextAlignment(.center)
                                .padding(.horizontal, 36)
                        }
                    }
                    .padding(.top, 20)
                    .padding(.bottom, 12)

                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle(title: "Текущий пароль")
                        passwordField(
                            placeholder: "Введите текущий пароль",
                            text: $viewModel.oldPassword,
                            isVisible: $showOld
                        )
                    }
                    .padding(.horizontal, 20)

                    VStack(alignment: .leading, spacing: 10) {
                        SectionTitle(title: "Новый пароль")
                        VStack(spacing: 10) {
                            passwordField(
                                placeholder: "Введите новый пароль",
                                text: $viewModel.newPassword,
                                isVisible: $showNew
                            )
                            passwordField(
                                placeholder: "Подтвердите новый пароль",
                                text: $viewModel.confirmPassword,
                                isVisible: $showConfirm
                            )
                        }
                    }
                    .padding(.horizontal, 20)

                    if let errorMessage = viewModel.errorMessage {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .font(.system(size: 13))
                                .foregroundColor(AppTheme.danger)
                            Text(errorMessage)
                                .font(.system(size: 13))
                                .foregroundColor(AppTheme.danger)
                                .multilineTextAlignment(.leading)
                            Spacer()
                        }
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(AppTheme.danger.opacity(0.08))
                        .cornerRadius(AppTheme.radiusS)
                        .overlay(
                            RoundedRectangle(cornerRadius: AppTheme.radiusS)
                                .stroke(AppTheme.danger.opacity(0.2), lineWidth: 0.5)
                        )
                        .padding(.horizontal, 20)
                    }

                    AppButton(
                        title: "Изменить пароль",
                        isLoading: viewModel.isLoading,
                        style: viewModel.oldPassword.isEmpty || viewModel.newPassword.isEmpty ? .secondary : .primary
                    ) {
                        Task {
                            await viewModel.changePassword()
                            if viewModel.isSuccess {
                                Haptics.success()
                                dismiss()
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                    .disabled(viewModel.isLoading || viewModel.oldPassword.isEmpty || viewModel.newPassword.isEmpty)
                    .opacity(viewModel.oldPassword.isEmpty || viewModel.newPassword.isEmpty ? 0.7 : 1)

                    Color.clear.frame(height: 20)
                }
            }
            .scrollIndicators(.hidden)
        }
        .navigationTitle("Смена пароля")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            viewModel.attach(session: session)
        }
    }

    private func passwordField(placeholder: String, text: Binding<String>, isVisible: Binding<Bool>) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "lock")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(AppTheme.textSecondary)
                .frame(width: 20)

            Rectangle()
                .fill(AppTheme.cardBorder.opacity(0.6))
                .frame(width: 1, height: 20)

            Group {
                if isVisible.wrappedValue {
                    TextField("", text: text, prompt: Text(placeholder).foregroundColor(AppTheme.textTertiary))
                        .applyPasswordInputModifiers()
                } else {
                    SecureField("", text: text, prompt: Text(placeholder).foregroundColor(AppTheme.textTertiary))
                        .applyPasswordInputModifiers()
                }
            }
            .font(.system(size: 14))
            .foregroundColor(AppTheme.textPrimary)
            .tint(AppTheme.accent)

            Button {
                isVisible.wrappedValue.toggle()
            } label: {
                Image(systemName: isVisible.wrappedValue ? "eye.slash" : "eye")
                    .font(.system(size: 14))
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 50)
        .background(AppTheme.card)
        .cornerRadius(AppTheme.radiusM)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.radiusM)
                .stroke(AppTheme.cardBorder.opacity(0.5), lineWidth: 0.5)
        )
    }
}

#Preview {
    NavigationStack {
        ChangePasswordView()
            .environmentObject(SessionViewModel())
    }
}

private extension View {
    @ViewBuilder
    func applyPasswordInputModifiers() -> some View {
        #if os(iOS)
        if #available(iOS 15.0, *) {
            self
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
        } else {
            self
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
        }
        #else
        self
        #endif
    }
}
