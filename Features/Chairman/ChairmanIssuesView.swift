import SwiftUI
import Combine

// MARK: - ViewModel

@MainActor
final class ChairmanIssuesViewModel: ObservableObject {
    @Published var issues: [IssueItem] = []
    @Published var isLoading = false
    @Published var toast: Toast?
    @Published var selectedStatus: String? = nil

    weak var session: SessionViewModel?

    func attach(session: SessionViewModel) { self.session = session }

    var filtered: [IssueItem] {
        guard let s = selectedStatus else { return issues }
        return issues.filter { $0.status == s }
    }

    func load() async {
        guard let token = session?.accessToken else { return }
        isLoading = true
        defer { isLoading = false }
        do {
            let res = try await APIClient.shared.getChairmanIssues(accessToken: token)
            withAnimation { issues = res.data }
        } catch {
            toast = Toast(error.localizedDescription, style: .error)
        }
    }

    func updateStatus(issue: IssueItem, status: String) async {
        guard let token = session?.accessToken else { return }
        do {
            let res = try await APIClient.shared.updateChairmanIssueStatus(
                id: issue.id,
                status: status,
                accessToken: token
            )
            if let idx = issues.firstIndex(where: { $0.id == issue.id }) {
                issues[idx] = res.data
            }
            Haptics.success()
            toast = Toast("Статус обновлён", style: .success)
        } catch {
            Haptics.error()
            toast = Toast(error.localizedDescription, style: .error)
        }
    }
}

// MARK: - View

struct ChairmanIssuesView: View {
    @EnvironmentObject private var session: SessionViewModel
    @StateObject private var viewModel = ChairmanIssuesViewModel()
    @State private var appeared = false

    // Используем те же значения, что и бэкенд (см. Issue::statuses)
    private let statuses: [(label: String, value: String?)] = [
        ("Все", nil),
        ("Новые", "new"),
        ("На рассмотрении", "in_review"),
        ("В работе", "in_progress"),
        ("Решены", "resolved"),
    ]

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()
            VStack(spacing: 0) {
                header
                    .padding(.horizontal, 20)
                    .padding(.vertical, 12)
                statusFilters
                    .padding(.bottom, 10)
                content
            }
        }
        .navigationBarHidden(true)
        .toast($viewModel.toast)
        .onAppear { viewModel.attach(session: session) }
        .task {
            await viewModel.load()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) { appeared = true }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("Заявки жителей")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(AppTheme.textPrimary)
                Text("\(viewModel.filtered.count) заявок")
                    .font(.system(size: 12))
                    .foregroundColor(AppTheme.textSecondary)
            }
            Spacer()
        }
    }

    private var statusFilters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(statuses, id: \.label) { item in
                    filterChip(label: item.label, value: item.value)
                }
            }
            .padding(.horizontal, 20)
        }
    }

    private func filterChip(label: String, value: String?) -> some View {
        let selected = viewModel.selectedStatus == value
        return Button {
            Haptics.light()
            withAnimation(.easeInOut(duration: 0.2)) { viewModel.selectedStatus = value }
        } label: {
            Text(label)
                .font(.system(size: 13, weight: .medium))
                .foregroundColor(selected ? .white : AppTheme.textSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 8)
                .background(RoundedRectangle(cornerRadius: 10).fill(selected ? AppTheme.accent : AppTheme.card))
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.issues.isEmpty {
            ScrollView { SkeletonList(count: 4) }
        } else if viewModel.filtered.isEmpty {
            EmptyStateView(
                icon: "exclamationmark.bubble",
                title: "Заявок нет",
                subtitle: "Жители ещё не отправили ни одной заявки"
            )
        } else {
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(Array(viewModel.filtered.enumerated()), id: \.element.id) { index, issue in
                        ChairmanIssueCard(issue: issue) { newStatus in
                            await viewModel.updateStatus(issue: issue, status: newStatus)
                        }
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
            .refreshable { await viewModel.load() }
        }
    }
}

// MARK: - Card

private struct ChairmanIssueCard: View {
    let issue: IssueItem
    let onStatusChange: (String) async -> Void

    @State private var showActions = false

    var statusColor: Color {
        switch issue.status {
        case "new":         return AppTheme.warning
        case "in_review":   return AppTheme.warning
        case "in_progress": return AppTheme.accent
        case "resolved":    return AppTheme.success
        case "rejected":    return AppTheme.textSecondary
        default:            return AppTheme.textSecondary
        }
    }

    var body: some View {
        AppCard(padding: 0) {
            VStack(spacing: 0) {
                Rectangle()
                    .fill(issue.isEmergency ? Color.red : statusColor)
                    .frame(height: 3)

                VStack(alignment: .leading, spacing: 10) {
                    if issue.isEmergency {
                        HStack(spacing: 5) {
                            Text("🆘")
                            Text("ЭКСТРЕННО")
                                .font(.system(size: 10, weight: .bold))
                                .tracking(0.5)
                        }
                        .foregroundColor(.white)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.red)
                        .clipShape(Capsule())
                    }

                    Text(issue.title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(AppTheme.textPrimary)
                        .lineLimit(2)

                    if let desc = issue.description, !desc.isEmpty {
                        Text(desc)
                            .font(.system(size: 13))
                            .foregroundColor(AppTheme.textSecondary)
                            .lineLimit(2)
                    }

                    // Информация о жителе (из chairman-api/issues)
                    if let name = issue.residentName, !name.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "person.fill")
                                .font(.system(size: 11))
                            Text(name + (issue.residentApartment.map { ", кв. \($0)" } ?? ""))
                                .font(.system(size: 12))
                        }
                        .foregroundColor(AppTheme.textSecondary)
                    }

                    if let addr = issue.address, !addr.isEmpty {
                        HStack(spacing: 4) {
                            Image(systemName: "mappin.circle")
                                .font(.system(size: 11))
                            Text(addr)
                                .font(.system(size: 12))
                        }
                        .foregroundColor(AppTheme.textSecondary)
                    }

                    if !issue.photos.isEmpty || !issue.videos.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(issue.photos, id: \.self) { path in
                                    AsyncImage(url: URL(string: APIClient.baseURL.absoluteString + path)) { phase in
                                        switch phase {
                                        case .success(let img): img.resizable().scaledToFill()
                                        default: Color.gray.opacity(0.2)
                                        }
                                    }
                                    .frame(width: 56, height: 56)
                                    .clipShape(RoundedRectangle(cornerRadius: 8))
                                }
                                ForEach(issue.videos, id: \.self) { _ in
                                    RoundedRectangle(cornerRadius: 8)
                                        .fill(Color.black.opacity(0.75))
                                        .frame(width: 56, height: 56)
                                        .overlay(
                                            Image(systemName: "play.fill")
                                                .foregroundColor(.white)
                                        )
                                }
                            }
                        }
                    }

                    HStack(spacing: 8) {
                        let cat = IssueCategory(rawValue: issue.category) ?? .other
                        HStack(spacing: 4) {
                            Text(cat.emoji)
                            Text(issue.categoryLabel)
                                .font(.system(size: 11))
                        }
                        .foregroundColor(AppTheme.textSecondary)

                        StatusBadge(status: issue.status, label: issue.statusLabel)

                        Spacer()

                        Text(formatDate(issue.createdAt))
                            .font(.system(size: 11))
                            .foregroundColor(AppTheme.textSecondary)
                    }

                    // Кнопки изменения статуса
                    if issue.status != "resolved" && issue.status != "rejected" {
                        HStack(spacing: 8) {
                            if issue.status == "new" || issue.status == "in_review" {
                                actionButton(title: "В работу", color: AppTheme.accent) {
                                    await onStatusChange("in_progress")
                                }
                            }
                            actionButton(title: "Решено", color: AppTheme.success) {
                                await onStatusChange("resolved")
                            }
                        }
                        .padding(.top, 2)
                    }
                }
                .padding(14)
            }
        }
    }

    private func actionButton(title: String, color: Color, action: @escaping () async -> Void) -> some View {
        Button {
            Haptics.light()
            Task { await action() }
        } label: {
            Text(title)
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(.white)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(color)
                .clipShape(Capsule())
        }
    }

    private func formatDate(_ ts: Int) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(ts))
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "d MMM, HH:mm"
        return f.string(from: date)
    }
}

#Preview {
    ChairmanIssuesView()
        .environmentObject(SessionViewModel())
}
