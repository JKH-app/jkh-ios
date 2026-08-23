import SwiftUI

struct LoginView: View {
    @StateObject private var viewModel = LoginViewModel()
    @EnvironmentObject private var session: SessionViewModel
    @State private var isPasswordVisible = false
    @State private var appeared = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 0) {
                        Spacer().frame(height: 60)

                        Image("AppLogo")
                            .resizable()
                            .scaledToFit()
                            .frame(width: 78, height: 78)
                            .padding(14)
                            .background(AppTheme.card)
                            .cornerRadius(AppTheme.radiusM)
                            .overlay(
                                RoundedRectangle(cornerRadius: AppTheme.radiusM)
                                    .stroke(AppTheme.cardBorder.opacity(0.6), lineWidth: 0.5)
                            )
                            .shadow(color: AppTheme.shadow(0.08), radius: 12, x: 0, y: 4)
                            .padding(.bottom, 32)

                        Text("С возвращением")
                            .font(.system(size: 26, weight: .bold))
                            .foregroundColor(AppTheme.textPrimary)
                            .padding(.bottom, 6)

                        Text("Войдите, чтобы продолжить")
                            .font(.system(size: 14))
                            .foregroundColor(AppTheme.textSecondary)
                            .padding(.bottom, 36)

                        VStack(spacing: 12) {
                            inputField(
                                icon: "envelope",
                                placeholder: "Email",
                                text: $viewModel.email,
                                isSecure: false
                            )

                            passwordField
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 14)

                        if let errorMessage = viewModel.errorMessage {
                            HStack(spacing: 8) {
                                Image(systemName: "exclamationmark.circle.fill")
                                    .font(.system(size: 14))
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
                            .padding(.horizontal, 24)
                            .padding(.bottom, 14)
                            .transition(.opacity)
                        }

                        AppButton(
                            title: "Войти",
                            isLoading: viewModel.isLoading,
                            style: .primary,
                            action: {
                                Task { await viewModel.login() }
                            }
                        )
                        .padding(.horizontal, 24)
                        .padding(.bottom, 24)

                        HStack(spacing: 10) {
                            Rectangle().fill(AppTheme.cardBorder.opacity(0.6)).frame(height: 1)
                            Text("или")
                                .font(.system(size: 12))
                                .foregroundColor(AppTheme.textSecondary)
                            Rectangle().fill(AppTheme.cardBorder.opacity(0.6)).frame(height: 1)
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 14)

                        NavigationLink {
                            RegisterView()
                        } label: {
                            Text("Создать аккаунт")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(AppTheme.accent)
                                .frame(maxWidth: .infinity)
                                .frame(height: 50)
                                .background(Color.clear)
                                .overlay(
                                    RoundedRectangle(cornerRadius: AppTheme.radiusM)
                                        .stroke(AppTheme.accent.opacity(0.5), lineWidth: 1)
                                )
                        }
                        .padding(.horizontal, 24)
                        .padding(.bottom, 16)

                        
                    }
                    .frame(maxWidth: .infinity)
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 16)
                }
                .scrollIndicators(.hidden)
            }
            .onAppear {
                viewModel.attach(session: session)
                withAnimation(.spring(response: 0.5, dampingFraction: 0.85)) {
                    appeared = true
                }
            }
            .animation(.spring(response: 0.3, dampingFraction: 0.7), value: viewModel.errorMessage)
        }
    }

    // MARK: - Fields

    private func inputField(icon: String, placeholder: String, text: Binding<String>, isSecure: Bool) -> some View {
        HStack(spacing: 12) {
            Image(systemName: icon)
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(AppTheme.textSecondary)
                .frame(width: 20)

            Rectangle()
                .fill(AppTheme.cardBorder.opacity(0.6))
                .frame(width: 1, height: 20)

            Group {
                if isSecure {
                    SecureField("", text: text, prompt: Text(placeholder).foregroundColor(AppTheme.textTertiary))
                        .applyPasswordInputModifiers()
                } else {
                    TextField("", text: text, prompt: Text(placeholder).foregroundColor(AppTheme.textTertiary))
                        .applyEmailInputModifiers()
                }
            }
            .font(.system(size: 15))
            .foregroundColor(AppTheme.textPrimary)
            .tint(AppTheme.accent)
        }
        .padding(.horizontal, 14)
        .frame(height: 52)
        .background(AppTheme.card)
        .cornerRadius(AppTheme.radiusM)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.radiusM)
                .stroke(AppTheme.cardBorder.opacity(0.6), lineWidth: 0.5)
        )
    }

    private var passwordField: some View {
        HStack(spacing: 12) {
            Image(systemName: "lock")
                .font(.system(size: 15, weight: .medium))
                .foregroundColor(AppTheme.textSecondary)
                .frame(width: 20)

            Rectangle()
                .fill(AppTheme.cardBorder.opacity(0.6))
                .frame(width: 1, height: 20)

            Group {
                if isPasswordVisible {
                    TextField("", text: $viewModel.password, prompt: Text("Пароль").foregroundColor(AppTheme.textTertiary))
                        .applyPasswordInputModifiers()
                } else {
                    SecureField("", text: $viewModel.password, prompt: Text("Пароль").foregroundColor(AppTheme.textTertiary))
                        .applyPasswordInputModifiers()
                }
            }
            .font(.system(size: 15))
            .foregroundColor(AppTheme.textPrimary)
            .tint(AppTheme.accent)

            Button {
                isPasswordVisible.toggle()
            } label: {
                Image(systemName: isPasswordVisible ? "eye.slash" : "eye")
                    .font(.system(size: 15))
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .padding(.horizontal, 14)
        .frame(height: 52)
        .background(AppTheme.card)
        .cornerRadius(AppTheme.radiusM)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.radiusM)
                .stroke(AppTheme.cardBorder.opacity(0.6), lineWidth: 0.5)
        )
    }
}

#Preview {
    LoginView()
        .environmentObject(SessionViewModel())
}

private extension View {
    @ViewBuilder
    func applyEmailInputModifiers() -> some View {
        #if os(iOS)
        if #available(iOS 15.0, *) {
            self
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .keyboardType(.emailAddress)
        } else {
            self
                .textInputAutocapitalization(.never)
                .disableAutocorrection(true)
                .keyboardType(.emailAddress)
        }
        #else
        self
        #endif
    }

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
