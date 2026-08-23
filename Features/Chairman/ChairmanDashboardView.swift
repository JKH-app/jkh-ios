import SwiftUI

struct ChairmanDashboardView: View {
    @EnvironmentObject private var session: SessionViewModel
    @StateObject private var viewModel = ChairmanDashboardViewModel()
    @State private var appeared = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        headerView
                            .padding(.horizontal, 20)
                            .padding(.top, 12)

                        if viewModel.isLoading {
                            HStack { Spacer(); ProgressView().tint(AppTheme.accent); Spacer() }
                                .padding(.top, 80)
                        } else if let jk = viewModel.jkInfo {
                            heroCard(jk: jk)
                                .padding(.horizontal, 20)
                                .opacity(appeared ? 1 : 0)
                                .offset(y: appeared ? 0 : 12)

                            statsGrid(jk: jk)
                                .padding(.horizontal, 20)
                                .opacity(appeared ? 1 : 0)
                                .offset(y: appeared ? 0 : 12)
                                .animation(.spring(response: 0.4, dampingFraction: 0.85).delay(0.05), value: appeared)

                            quickActionsSection
                                .opacity(appeared ? 1 : 0)
                                .offset(y: appeared ? 0 : 12)
                                .animation(.spring(response: 0.4, dampingFraction: 0.85).delay(0.10), value: appeared)
                        } else {
                            errorState
                                .padding(.horizontal, 20)
                                .padding(.top, 40)
                        }

                        Color.clear.frame(height: 20)
                    }
                }
                .scrollIndicators(.hidden)
                .refreshable {
                    await viewModel.load(session: session)
                }
            }
            .navigationBarHidden(true)
        }
        .task {
            await viewModel.load(session: session)
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                appeared = true
            }
        }
    }

    // MARK: - Header

    private var headerView: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Председатель")
                    .font(.system(size: 12))
                    .foregroundColor(AppTheme.textSecondary)
                    .textCase(.uppercase)
                    .tracking(0.6)
                Text(session.user?.name ?? "Председатель")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(AppTheme.textPrimary)
                    .lineLimit(1)
            }
            Spacer()
            NavigationLink {
                ProfileView()
            } label: {
                InitialsAvatar(name: session.user?.name ?? "П", size: 44)
            }
        }
    }

    // MARK: - Hero card

    private func heroCard(jk: JkInfo) -> some View {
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
                    Text("ВАШ ЖК")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white.opacity(0.7))
                        .tracking(0.8)
                    Text(jk.name)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(.white)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)
                }
                Spacer()
            }

            Divider().background(Color.white.opacity(0.15))

            HStack(spacing: 8) {
                Image(systemName: "mappin.and.ellipse")
                    .font(.system(size: 13))
                    .foregroundColor(.white.opacity(0.75))
                Text(jk.address)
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

    // MARK: - Stats

    private func statsGrid(jk: JkInfo) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            ChairmanStatCard(
                icon: "person.3.fill",
                color: AppTheme.accent,
                value: "\(jk.residents_count ?? 0)",
                label: "Жителей"
            )
            ChairmanStatCard(
                icon: "checkmark.seal.fill",
                color: AppTheme.success,
                value: jk.chairman?.name ?? "—",
                label: "Председатель"
            )
        }
    }

    // MARK: - Quick actions

    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Быстрые действия")
                .padding(.horizontal, 20)

            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 10) {
                    QuickChip(icon: "tray.full.fill",         title: "Заявки")
                    QuickChip(icon: "calendar",                title: "События")
                    QuickChip(icon: "checkmark.square.fill",   title: "Голосования")
                    QuickChip(icon: "doc.text.fill",           title: "Отчёты")
                    QuickChip(icon: "person.3.fill",           title: "Жители")
                }
                .padding(.horizontal, 20)
            }
        }
    }

    // MARK: - Error

    private var errorState: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().fill(AppTheme.danger.opacity(0.10))
                    .frame(width: 88, height: 88)
                Image(systemName: "exclamationmark.triangle")
                    .font(.system(size: 30))
                    .foregroundColor(AppTheme.danger)
            }
            if let error = viewModel.errorMessage {
                Text(error)
                    .font(.system(size: 13))
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
            }
            AppButton(title: "Повторить", style: .secondary) {
                Task { await viewModel.load(session: session) }
            }
            .frame(maxWidth: 180)
        }
        .frame(maxWidth: .infinity)
    }
}

// MARK: - Subcomponents

private struct ChairmanStatCard: View {
    let icon: String
    let color: Color
    let value: String
    let label: String

    var body: some View {
        AppCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                AccentIconBubble(systemName: icon, size: 38, iconSize: 16, color: color)
                VStack(alignment: .leading, spacing: 3) {
                    Text(value)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(AppTheme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                    Text(label)
                        .font(.system(size: 11))
                        .foregroundColor(AppTheme.textSecondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(minHeight: 92)
        }
    }
}

private struct QuickChip: View {
    let icon: String
    let title: String

    var body: some View {
        VStack(spacing: 8) {
            AccentIconBubble(systemName: icon, size: 48, iconSize: 18)
            Text(title)
                .font(.system(size: 11, weight: .medium))
                .foregroundColor(AppTheme.textPrimary)
                .lineLimit(1)
        }
        .frame(width: 80)
        .padding(.vertical, 12)
        .background(AppTheme.card)
        .cornerRadius(AppTheme.radiusM)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.radiusM)
                .stroke(AppTheme.cardBorder.opacity(0.5), lineWidth: 0.5)
        )
        .shadow(color: AppTheme.shadow(0.05), radius: 4, x: 0, y: 2)
    }
}

#Preview {
    ChairmanDashboardView()
        .environmentObject(SessionViewModel())
}
