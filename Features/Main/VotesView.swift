import SwiftUI
import Combine

// MARK: - ViewModel

@MainActor
final class VotesViewModel: ObservableObject {
    @Published var votes: [VoteItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var toast: Toast?

    private let api = APIClient.shared

    func load(session: SessionViewModel) async {
        guard let token = session.accessToken else { return }
        isLoading = true
        errorMessage = nil
        do {
            let resp = try await api.getVotes(accessToken: token)
            votes = resp.data ?? []
        } catch {
            if isUnauthorized(error) {
                if await session.refreshAccessToken() { await load(session: session); return }
            }
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func submit(session: SessionViewModel, voteId: String, optionId: String) async {
        guard let token = session.accessToken else { return }
        do {
            let resp = try await api.submitVote(accessToken: token, voteId: voteId, optionId: optionId)
            if resp.success, let updated = resp.data {
                if let idx = votes.firstIndex(where: { $0.id == updated.id }) {
                    votes[idx] = updated
                }
                Haptics.success()
                toast = Toast("Голос принят", style: .success)
            } else {
                Haptics.warning()
                toast = Toast(resp.message ?? "Ошибка", style: .warning)
            }
        } catch {
            Haptics.error()
            toast = Toast(error.localizedDescription, style: .error)
        }
    }
}

// MARK: - Filter

enum VoteFilter: Hashable {
    case all, active, closed, mine
}

// MARK: - Main View

struct VotesView: View {
    @EnvironmentObject private var session: SessionViewModel
    @StateObject private var viewModel = VotesViewModel()
    @State private var appeared = false
    @State private var filter: VoteFilter = .all

    var activeVotes: [VoteItem] { viewModel.votes.filter { $0.isActive } }
    var closedVotes: [VoteItem] { viewModel.votes.filter { !$0.isActive } }
    var myVotes: [VoteItem] { viewModel.votes.filter { $0.has_voted } }

    var filteredVotes: [VoteItem] {
        switch filter {
        case .all:    return viewModel.votes
        case .active: return activeVotes
        case .closed: return closedVotes
        case .mine:   return myVotes
        }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                VStack(spacing: 0) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Голосования")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundColor(AppTheme.textPrimary)
                            Text("\(viewModel.votes.count) всего · \(activeVotes.count) активных")
                                .font(.system(size: 12))
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 14)

                    SegmentedTabs(
                        selection: $filter,
                        tabs: [
                            SegmentedTab(value: .all, label: "Все", count: viewModel.votes.count),
                            SegmentedTab(value: .active, label: "Активные", count: activeVotes.count),
                            SegmentedTab(value: .closed, label: "Завершённые", count: closedVotes.count),
                            SegmentedTab(value: .mine, label: "Мои", count: myVotes.count)
                        ]
                    )
                    .padding(.horizontal, 20)
                    .padding(.bottom, 14)

                    content
                }
            }
            .navigationBarHidden(true)
            .toast($viewModel.toast)
            .task {
                await viewModel.load(session: session)
                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                    appeared = true
                }
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.votes.isEmpty {
            ScrollView { SkeletonList(count: 6) }
        } else if let err = viewModel.errorMessage, viewModel.votes.isEmpty {
            VStack(spacing: 14) {
                ZStack {
                    Circle().fill(AppTheme.danger.opacity(0.10))
                        .frame(width: 88, height: 88)
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 30))
                        .foregroundColor(AppTheme.danger)
                }
                Text(err)
                    .font(.system(size: 13))
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                AppButton(title: "Повторить", style: .secondary) {
                    Task { await viewModel.load(session: session) }
                }
                .frame(maxWidth: 180)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if filteredVotes.isEmpty {
            EmptyStateView(
                icon: emptyIcon,
                title: emptyTitle,
                subtitle: emptySubtitle
            )
        } else {
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(Array(filteredVotes.enumerated()), id: \.element.id) { index, vote in
                        NavigationLink(destination: VoteDetailView(voteId: vote.id, viewModel: viewModel)) {
                            VoteRowView(vote: vote)
                        }
                        .buttonStyle(.plain)
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 12)
                        .animation(
                            .spring(response: 0.35, dampingFraction: 0.85).delay(Double(index) * 0.03),
                            value: appeared
                        )
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
            .refreshable { await viewModel.load(session: session) }
        }
    }

    private var emptyIcon: String {
        switch filter {
        case .all:    return "checkmark.square"
        case .active: return "clock"
        case .closed: return "archivebox"
        case .mine:   return "person.crop.circle.badge.checkmark"
        }
    }
    private var emptyTitle: String {
        switch filter {
        case .all:    return "Нет голосований"
        case .active: return "Активных нет"
        case .closed: return "Завершённых нет"
        case .mine:   return "Вы пока не голосовали"
        }
    }
    private var emptySubtitle: String? {
        switch filter {
        case .all:    return "Здесь появятся голосования"
        case .active: return "Все голосования сейчас завершены"
        case .closed: return nil
        case .mine:   return "Перейдите в активные, чтобы проголосовать"
        }
    }
}

// MARK: - Row

private struct VoteRowView: View {
    let vote: VoteItem

    var body: some View {
        AppCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    AppBadge(
                        text: vote.isActive ? "Активно" : "Завершено",
                        color: vote.isActive ? AppTheme.success : AppTheme.textSecondary
                    )
                    if vote.is_anonymous {
                        AppBadge(text: "Анонимное", color: AppTheme.accentLight)
                    }
                    Spacer()
                    if vote.has_voted {
                        HStack(spacing: 3) {
                            Image(systemName: "checkmark")
                                .font(.system(size: 9, weight: .bold))
                            Text("Голос")
                                .font(.system(size: 10, weight: .semibold))
                        }
                        .foregroundColor(AppTheme.accent)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(AppTheme.accent.opacity(0.10))
                        .cornerRadius(6)
                    }
                }

                Text(vote.title)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(AppTheme.textPrimary)
                    .multilineTextAlignment(.leading)
                    .lineLimit(2)

                HStack(spacing: 14) {
                    Label("\(vote.options.count) вар.", systemImage: "list.bullet")
                        .font(.system(size: 11))
                        .foregroundColor(AppTheme.textSecondary)
                    Label("\(vote.total_votes)", systemImage: "person.2")
                        .font(.system(size: 11))
                        .foregroundColor(AppTheme.textSecondary)
                    Spacer()
                    if let endsAt = vote.ends_at_formatted {
                        HStack(spacing: 4) {
                            Image(systemName: "clock")
                                .font(.system(size: 10))
                            Text(endsAt)
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundColor(AppTheme.warning)
                    }
                }
            }
        }
    }
}

// MARK: - Detail View

struct VoteDetailView: View {
    let voteId: String
    @ObservedObject var viewModel: VotesViewModel
    @EnvironmentObject private var session: SessionViewModel

    @State private var vote: VoteItem?
    @State private var isLoading = true
    @State private var selectedOptionId: String? = nil
    @State private var isSubmitting = false
    @State private var loadError: String?

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    if isLoading {
                        HStack { Spacer(); ProgressView().tint(AppTheme.accent); Spacer() }
                            .padding(.top, 80)
                    } else if let v = vote {
                        VoteContentView(
                            vote: v,
                            selectedOptionId: $selectedOptionId,
                            isSubmitting: $isSubmitting,
                            onSubmit: {
                                guard let opt = selectedOptionId else { return }
                                isSubmitting = true
                                Task {
                                    await viewModel.submit(session: session, voteId: v.id, optionId: opt)
                                    await loadVote()
                                    isSubmitting = false
                                }
                            }
                        )
                    } else {
                        VStack(spacing: 14) {
                            ZStack {
                                Circle().fill(AppTheme.danger.opacity(0.10))
                                    .frame(width: 88, height: 88)
                                Image(systemName: "exclamationmark.triangle")
                                    .font(.system(size: 30))
                                    .foregroundColor(AppTheme.danger)
                            }
                            Text(loadError ?? "Не удалось загрузить голосование")
                                .font(.system(size: 13))
                                .foregroundColor(AppTheme.textSecondary)
                                .multilineTextAlignment(.center)
                            AppButton(title: "Повторить", style: .secondary) {
                                Task { await loadVote() }
                            }
                            .frame(maxWidth: 180)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 60)
                    }
                }
                .padding(20)
            }
            .scrollIndicators(.hidden)
        }
        .navigationBarTitleDisplayMode(.inline)
        .task { await loadVote() }
    }

    private func loadVote() async {
        guard let token = session.accessToken else { return }
        isLoading = true
        loadError = nil
        do {
            let resp = try await APIClient.shared.getVoteDetail(accessToken: token, id: voteId)
            if resp.success, let item = resp.data {
                vote = item
            } else {
                loadError = resp.message ?? "Голосование недоступно"
            }
        } catch {
            if isUnauthorized(error), await session.refreshAccessToken() {
                await loadVote(); return
            }
            loadError = error.localizedDescription
        }
        isLoading = false
    }
}

private struct VoteContentView: View {
    let vote: VoteItem
    @Binding var selectedOptionId: String?
    @Binding var isSubmitting: Bool
    let onSubmit: () -> Void

    var canVote: Bool { vote.isActive && !vote.has_voted }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Hero блок
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 6) {
                    Text(vote.isActive ? "АКТИВНО" : "ЗАВЕРШЕНО")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundColor(.white)
                        .tracking(0.8)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.white.opacity(0.15))
                        .cornerRadius(4)
                    if vote.is_anonymous {
                        HStack(spacing: 3) {
                            Image(systemName: "eye.slash")
                                .font(.system(size: 9))
                            Text("АНОНИМНОЕ")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(0.8)
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.white.opacity(0.15))
                        .cornerRadius(4)
                    }
                    Spacer()
                }

                Text(vote.title)
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                    .multilineTextAlignment(.leading)

                if let desc = vote.description, !desc.isEmpty {
                    Text(desc)
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.78))
                        .multilineTextAlignment(.leading)
                }

                if let endsAt = vote.ends_at_formatted {
                    HStack(spacing: 6) {
                        Image(systemName: "clock")
                            .font(.system(size: 11))
                        Text("До \(endsAt)")
                            .font(.system(size: 12, weight: .medium))
                    }
                    .foregroundColor(.white.opacity(0.9))
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(Color.white.opacity(0.12))
                    .cornerRadius(6)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(AppTheme.heroGradient)
            .cornerRadius(AppTheme.radiusL)
            .shadow(color: AppTheme.accent.opacity(0.18), radius: 10, x: 0, y: 4)

            // Ваш голос
            if let votedId = vote.user_voted_option_id,
               let votedOption = vote.options.first(where: { $0.id == votedId }) {
                AppCard(padding: 12) {
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.circle.fill")
                            .foregroundColor(AppTheme.accent)
                            .font(.system(size: 16))
                        VStack(alignment: .leading, spacing: 2) {
                            Text("ВАШ ГОЛОС")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(AppTheme.textSecondary)
                                .tracking(0.8)
                            Text(votedOption.text)
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(AppTheme.textPrimary)
                        }
                        Spacer()
                    }
                }
            }

            // Варианты
            VStack(spacing: 8) {
                ForEach(vote.options) { option in
                    OptionView(
                        option: option,
                        totalVotes: vote.total_votes,
                        isSelected: selectedOptionId == option.id,
                        isVoted: vote.has_voted || !vote.isActive,
                        isMyVote: vote.user_voted_option_id == option.id,
                        canSelect: canVote,
                        onTap: {
                            if canVote {
                                Haptics.light()
                                withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                                    selectedOptionId = option.id
                                }
                            }
                        }
                    )
                }
            }

            HStack(spacing: 4) {
                Image(systemName: "person.2")
                    .font(.system(size: 11))
                Text("\(vote.total_votes) \(pluralVotes(vote.total_votes))")
                    .font(.system(size: 12, weight: .medium))
                Spacer()
            }
            .foregroundColor(AppTheme.textSecondary)

            if canVote {
                AppButton(
                    title: "Проголосовать",
                    isLoading: isSubmitting,
                    style: selectedOptionId != nil ? .primary : .secondary,
                    action: onSubmit
                )
                .disabled(selectedOptionId == nil || isSubmitting)
                .opacity(selectedOptionId == nil ? 0.55 : 1)
            }
        }
    }

    private func pluralVotes(_ n: Int) -> String {
        let mod = n % 10
        if mod == 1 && n % 100 != 11 { return "голос" }
        if mod >= 2 && mod <= 4 && !(n % 100 >= 12 && n % 100 <= 14) { return "голоса" }
        return "голосов"
    }
}

private struct OptionView: View {
    let option: VoteOption
    let totalVotes: Int
    let isSelected: Bool
    let isVoted: Bool
    let isMyVote: Bool
    let canSelect: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 10) {
                    Image(systemName: isVoted
                          ? (isMyVote ? "checkmark.circle.fill" : "circle")
                          : (isSelected ? "checkmark.circle.fill" : "circle"))
                        .font(.system(size: 16))
                        .foregroundColor(
                            (isVoted && isMyVote) || (!isVoted && isSelected)
                                ? AppTheme.accent
                                : AppTheme.textSecondary
                        )
                    Text(option.text)
                        .font(.system(size: 14, weight: .medium))
                        .foregroundColor(AppTheme.textPrimary)
                        .multilineTextAlignment(.leading)
                    Spacer()
                    if isVoted {
                        Text("\(option.percentage)%")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(isMyVote ? AppTheme.accent : AppTheme.textSecondary)
                    }
                }

                if isVoted {
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(AppTheme.cardBorder.opacity(0.4))
                                .frame(height: 5)
                            Capsule()
                                .fill(isMyVote ? AppTheme.accentGradient : LinearGradient(colors: [AppTheme.textSecondary.opacity(0.55), AppTheme.textSecondary.opacity(0.35)], startPoint: .leading, endPoint: .trailing))
                                .frame(
                                    width: max(0, geo.size.width * CGFloat(option.percentage) / 100),
                                    height: 5
                                )
                        }
                    }
                    .frame(height: 5)

                    Text("\(option.votes_count) чел.")
                        .font(.system(size: 11))
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
            .padding(12)
            .background(
                isSelected && !isVoted ? AppTheme.accent.opacity(0.06) : AppTheme.card
            )
            .cornerRadius(AppTheme.radiusM)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.radiusM)
                    .stroke(
                        isSelected && !isVoted ? AppTheme.accent : AppTheme.cardBorder.opacity(0.5),
                        lineWidth: isSelected && !isVoted ? 1.5 : 0.5
                    )
            )
        }
        .buttonStyle(.plain)
    }
}
