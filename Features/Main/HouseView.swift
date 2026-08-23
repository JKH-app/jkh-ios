import SwiftUI

struct HouseView: View {
    @StateObject private var viewModel = HouseViewModel()
    @EnvironmentObject private var session: SessionViewModel
    @State private var appeared = false

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    Text("Дом")
                        .font(.system(size: 22, weight: .bold))
                        .foregroundColor(AppTheme.textPrimary)
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 14)

                content
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task {
            viewModel.attach(session: session)
            await viewModel.loadJkInfo()
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                appeared = true
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.jkInfo == nil {
            VStack {
                Spacer()
                ProgressView().tint(AppTheme.accent)
                Spacer()
            }
        } else if let errorMessage = viewModel.errorMessage {
            VStack(spacing: 14) {
                ZStack {
                    Circle().fill(AppTheme.danger.opacity(0.10))
                        .frame(width: 88, height: 88)
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 30))
                        .foregroundColor(AppTheme.danger)
                }
                Text(errorMessage)
                    .font(.system(size: 13))
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                AppButton(title: "Повторить", style: .secondary) {
                    Task { await viewModel.refresh() }
                }
                .frame(maxWidth: 180)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if let jkInfo = viewModel.jkInfo {
            ScrollView {
                VStack(spacing: 14) {
                    heroCard(jkInfo: jkInfo)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 12)

                    chairmanCard(jkInfo: jkInfo)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 12)
                        .animation(.spring(response: 0.4, dampingFraction: 0.85).delay(0.05), value: appeared)

                    if let residents = jkInfo.residents_count {
                        statsCard(residents: residents)
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 12)
                            .animation(.spring(response: 0.4, dampingFraction: 0.85).delay(0.10), value: appeared)
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
            .refreshable {
                await viewModel.refresh()
            }
        } else {
            EmptyStateView(
                icon: "house",
                title: "Нет информации о доме",
                subtitle: "Вы не привязаны к жилому комплексу"
            )
        }
    }

    // MARK: - Cards

    private func heroCard(jkInfo: JkInfo) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: AppTheme.radiusS)
                        .fill(Color.white.opacity(0.12))
                        .frame(width: 48, height: 48)
                    Image(systemName: "building.2.fill")
                        .font(.system(size: 22))
                        .foregroundColor(.white)
                }

                VStack(alignment: .leading, spacing: 3) {
                    Text("ЖИЛОЙ КОМПЛЕКС")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white.opacity(0.7))
                        .tracking(0.8)
                    Text(jkInfo.name)
                        .font(.system(size: 19, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
            }

            Divider().background(Color.white.opacity(0.15))

            HStack(spacing: 10) {
                Image(systemName: "mappin.and.ellipse")
                    .font(.system(size: 14))
                    .foregroundColor(.white.opacity(0.75))
                Text(jkInfo.address)
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.85))
                    .multilineTextAlignment(.leading)
                Spacer()
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(18)
        .background(AppTheme.heroGradient)
        .cornerRadius(AppTheme.radiusL)
        .shadow(color: AppTheme.accent.opacity(0.18), radius: 10, x: 0, y: 4)
    }

    private func chairmanCard(jkInfo: JkInfo) -> some View {
        AppCard(padding: 14) {
            HStack(spacing: 12) {
                if let chairman = jkInfo.chairman {
                    InitialsAvatar(name: chairman.name, size: 46)

                    VStack(alignment: .leading, spacing: 4) {
                        Text("ПРЕДСЕДАТЕЛЬ")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(AppTheme.textSecondary)
                            .tracking(0.8)
                        Text(chairman.name)
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(AppTheme.textPrimary)
                            .lineLimit(1)
                    }
                    Spacer()
                    Image(systemName: "checkmark.seal.fill")
                        .font(.system(size: 16))
                        .foregroundColor(AppTheme.success)
                } else {
                    AccentIconBubble(systemName: "person", size: 46, iconSize: 20, color: AppTheme.textSecondary)
                    VStack(alignment: .leading, spacing: 4) {
                        Text("ПРЕДСЕДАТЕЛЬ")
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(AppTheme.textSecondary)
                            .tracking(0.8)
                        Text("Не назначен")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(AppTheme.textPrimary)
                    }
                    Spacer()
                }
            }
        }
    }

    private func statsCard(residents: Int) -> some View {
        AppCard(padding: 14) {
            HStack(spacing: 12) {
                AccentIconBubble(systemName: "person.3.fill", size: 46, iconSize: 20)
                VStack(alignment: .leading, spacing: 3) {
                    Text("\(residents)")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(AppTheme.textPrimary)
                    Text("ЖИТЕЛЕЙ")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(AppTheme.textSecondary)
                        .tracking(0.8)
                }
                Spacer()
            }
        }
    }
}

#Preview {
    NavigationStack {
        HouseView()
            .environmentObject(SessionViewModel())
    }
}
