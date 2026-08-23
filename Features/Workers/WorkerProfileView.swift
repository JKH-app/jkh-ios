import SwiftUI
import Combine

struct WorkerProfileView: View {
    @EnvironmentObject private var session: SessionViewModel
    @StateObject private var viewModel = WorkerProfileViewModel()
    @State private var appeared = false

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 16) {
                    headerCard
                        .padding(.horizontal, 20)
                        .padding(.top, 12)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 12)

                    if let p = viewModel.profile {
                        statsRow(profile: p)
                            .padding(.horizontal, 20)
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 12)
                            .animation(.spring(response: 0.4, dampingFraction: 0.85).delay(0.05), value: appeared)

                        availabilityCard(profile: p)
                            .padding(.horizontal, 20)
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 12)
                            .animation(.spring(response: 0.4, dampingFraction: 0.85).delay(0.10), value: appeared)
                    }

                    if let specs = viewModel.profile?.specializations, !specs.isEmpty {
                        specializationsCard(specs: specs)
                            .padding(.horizontal, 20)
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 12)
                            .animation(.spring(response: 0.4, dampingFraction: 0.85).delay(0.15), value: appeared)
                    }

                    logoutButton
                        .padding(.horizontal, 20)
                        .padding(.top, 4)
                        .opacity(appeared ? 1 : 0)
                        .animation(.easeInOut(duration: 0.3).delay(0.2), value: appeared)

                    Color.clear.frame(height: 24)
                }
            }
            .scrollIndicators(.hidden)
            .refreshable { await viewModel.load() }

            if viewModel.isLoading && viewModel.profile == nil {
                ProgressView().tint(AppTheme.accent)
            }
        }
        .navigationTitle("Профиль")
        .navigationBarTitleDisplayMode(.inline)
        .toast($viewModel.toast)
        .onAppear { viewModel.attach(session: session) }
        .task {
            await viewModel.load()
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                appeared = true
            }
        }
    }

    // MARK: - Header

    private var headerCard: some View {
        VStack(spacing: 14) {
            ZStack {
                if let avatar = viewModel.profile?.avatar,
                   !avatar.isEmpty,
                   let url = URL(string: avatar) {
                    AsyncImage(url: url) { image in
                        image.resizable().scaledToFill()
                    } placeholder: {
                        InitialsAvatar(name: viewModel.profile?.name ?? session.user?.name ?? "?", size: 96)
                    }
                    .frame(width: 96, height: 96)
                    .clipShape(Circle())
                } else {
                    InitialsAvatar(name: viewModel.profile?.name ?? session.user?.name ?? "?", size: 96)
                }
            }
            .shadow(color: AppTheme.shadow(0.15), radius: 12, x: 0, y: 6)

            VStack(spacing: 4) {
                Text(viewModel.profile?.name ?? session.user?.name ?? "")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(AppTheme.textPrimary)

                if let phone = viewModel.profile?.phone, !phone.isEmpty {
                    Text(phone)
                        .font(.system(size: 13))
                        .foregroundColor(AppTheme.textSecondary)
                }
            }

            if let p = viewModel.profile {
                HStack(spacing: 5) {
                    ForEach(0..<5, id: \.self) { i in
                        Image(systemName: Double(i) < p.rating ? "star.fill" : "star")
                            .font(.system(size: 20))
                            .foregroundColor(AppTheme.warning)
                    }
                }
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 18)
    }

    // MARK: - Stats

    private func statsRow(profile: WorkerProfile) -> some View {
        HStack(spacing: 12) {
            statCard(
                title: "Рейтинг",
                value: String(format: "%.1f", profile.rating),
                icon: "star.fill",
                color: AppTheme.warning
            )
            statCard(
                title: "Работ",
                value: "\(profile.completedJobs)",
                icon: "checkmark.seal.fill",
                color: AppTheme.success
            )
        }
    }

    private func statCard(title: String, value: String, icon: String, color: Color) -> some View {
        AppCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                AccentIconBubble(systemName: icon, size: 38, iconSize: 16, color: color)
                VStack(alignment: .leading, spacing: 3) {
                    Text(value)
                        .font(.system(size: 20, weight: .bold))
                        .foregroundColor(AppTheme.textPrimary)
                    Text(title.uppercased())
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(AppTheme.textSecondary)
                        .tracking(0.8)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    // MARK: - Availability

    private func availabilityCard(profile: WorkerProfile) -> some View {
        AppCard(padding: 14) {
            HStack(spacing: 12) {
                AccentIconBubble(
                    systemName: profile.isAvailable ? "person.fill.checkmark" : "person.fill.xmark",
                    size: 42,
                    iconSize: 16,
                    color: profile.isAvailable ? AppTheme.success : AppTheme.textSecondary
                )

                VStack(alignment: .leading, spacing: 2) {
                    Text("Принимаю заявки")
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(AppTheme.textPrimary)
                    Text(profile.isAvailable ? "Вы видны жильцам" : "Заявки на вас не приходят")
                        .font(.system(size: 11))
                        .foregroundColor(AppTheme.textSecondary)
                }
                Spacer()
                Toggle("", isOn: Binding(
                    get: { profile.isAvailable },
                    set: { newVal in
                        Task { await viewModel.toggleAvailability(to: newVal) }
                    }
                ))
                .labelsHidden()
                .tint(AppTheme.accent)
            }
        }
    }

    // MARK: - Specializations

    private func specializationsCard(specs: [String]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            SectionTitle(title: "Специализации")

            AppCard(padding: 14) {
                FlowLayout(spacing: 6) {
                    ForEach(specs, id: \.self) { raw in
                        let s = WorkerSpec(rawValue: raw) ?? .other
                        HStack(spacing: 4) {
                            Text(s.emoji)
                                .font(.system(size: 12))
                            Text(s.label)
                                .font(.system(size: 12, weight: .medium))
                        }
                        .foregroundColor(AppTheme.accent)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 6)
                        .background(AppTheme.accent.opacity(0.08))
                        .cornerRadius(6)
                    }
                }
            }
        }
    }

    // MARK: - Logout

    private var logoutButton: some View {
        Button {
            Haptics.warning()
            Task { await session.signOut() }
        } label: {
            HStack {
                Image(systemName: "rectangle.portrait.and.arrow.right")
                    .font(.system(size: 14, weight: .semibold))
                Text("Выйти")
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

@MainActor
final class WorkerProfileViewModel: ObservableObject {
    @Published var profile: WorkerProfile?
    @Published var isLoading = false
    @Published var toast: Toast?

    weak var session: SessionViewModel?

    func attach(session: SessionViewModel) {
        self.session = session
    }

    func load() async {
        guard let token = session?.accessToken else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let response = try await APIClient.shared.getWorkerProfile(accessToken: token)
            withAnimation { profile = response.data }
        } catch {
            toast = Toast(error.localizedDescription, style: .error)
        }
    }

    func toggleAvailability(to value: Bool) async {
        guard let token = session?.accessToken else { return }
        do {
            let response = try await APIClient.shared.toggleWorkerAvailability(isAvailable: value, accessToken: token)
            withAnimation { profile = response.data }
            Haptics.success()
            toast = Toast(value ? "Вы принимаете заявки" : "Заявки отключены", style: .success)
        } catch {
            Haptics.error()
            toast = Toast(error.localizedDescription, style: .error)
        }
    }
}

// MARK: - FlowLayout (для тегов в несколько строк)

struct FlowLayout: Layout {
    var spacing: CGFloat = 8

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let maxWidth = proposal.width ?? .infinity
        var totalHeight: CGFloat = 0
        var lineWidth: CGFloat = 0
        var lineHeight: CGFloat = 0
        for sv in subviews {
            let sz = sv.sizeThatFits(.unspecified)
            if lineWidth + sz.width > maxWidth, lineWidth > 0 {
                totalHeight += lineHeight + spacing
                lineWidth = sz.width + spacing
                lineHeight = sz.height
            } else {
                lineWidth += sz.width + spacing
                lineHeight = max(lineHeight, sz.height)
            }
        }
        totalHeight += lineHeight
        return CGSize(width: maxWidth.isFinite ? maxWidth : lineWidth, height: totalHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var x = bounds.minX
        var y = bounds.minY
        var lineHeight: CGFloat = 0
        for sv in subviews {
            let sz = sv.sizeThatFits(.unspecified)
            if x + sz.width > bounds.maxX, x > bounds.minX {
                x = bounds.minX
                y += lineHeight + spacing
                lineHeight = 0
            }
            sv.place(at: CGPoint(x: x, y: y), proposal: ProposedViewSize(sz))
            x += sz.width + spacing
            lineHeight = max(lineHeight, sz.height)
        }
    }
}

#Preview {
    NavigationStack {
        WorkerProfileView()
            .environmentObject(SessionViewModel())
    }
}
