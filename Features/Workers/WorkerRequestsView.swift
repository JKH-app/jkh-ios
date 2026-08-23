import SwiftUI
import Combine

struct WorkerRequestsView: View {
    @EnvironmentObject private var session: SessionViewModel
    @StateObject private var viewModel = WorkerRequestsViewModel()
    @State private var appeared = false

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Заявки")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(AppTheme.textPrimary)
                        Text("\(viewModel.requests.count) активных")
                            .font(.system(size: 12))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 14)

                content
            }
        }
        .navigationBarHidden(true)
        .toast($viewModel.toast)
        .onAppear { viewModel.attach(session: session) }
        .task {
            await viewModel.load()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                appeared = true
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.requests.isEmpty {
            ScrollView { SkeletonList(count: 4) }
        } else if viewModel.requests.isEmpty {
            EmptyStateView(
                icon: "tray",
                title: "Заявок пока нет",
                subtitle: "Когда жители вызовут вас — заявки появятся здесь"
            )
        } else {
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(Array(viewModel.requests.enumerated()), id: \.element.id) { index, req in
                        IncomingRequestCard(request: req) { action in
                            Task { await viewModel.perform(action, on: req) }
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
                .animation(.easeInOut(duration: 0.25), value: viewModel.requests.map(\.status))
            }
            .scrollIndicators(.hidden)
            .refreshable { await viewModel.load() }
        }
    }
}

enum WorkerRequestAction {
    case accept
    case start
    case finish
    case cancel
}

private struct IncomingRequestCard: View {
    let request: WorkerRequestItem
    let onAction: (WorkerRequestAction) -> Void

    var body: some View {
        AppCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack {
                    HStack(spacing: 8) {
                        let spec = WorkerSpec(rawValue: request.type) ?? .other
                        Text(spec.emoji).font(.system(size: 18))
                        Text(spec.label)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(AppTheme.textPrimary)
                    }
                    Spacer()
                    StatusBadge(status: request.status, label: request.statusLabel)
                }

                if let desc = request.description, !desc.isEmpty {
                    Text(desc)
                        .font(.system(size: 13))
                        .foregroundColor(AppTheme.textSecondary)
                        .multilineTextAlignment(.leading)
                }

                if let address = request.address, !address.isEmpty {
                    HStack(spacing: 5) {
                        Image(systemName: "mappin.and.ellipse")
                            .font(.system(size: 11))
                        Text(address)
                            .font(.system(size: 12))
                    }
                    .foregroundColor(AppTheme.textSecondary)
                }

                switch request.status {
                case "pending":
                    Button {
                        Haptics.medium()
                        onAction(.accept)
                    } label: {
                        actionLabel(title: "Принять", systemImage: "checkmark.circle.fill", color: AppTheme.success)
                    }
                case "accepted":
                    Button {
                        Haptics.medium()
                        onAction(.start)
                    } label: {
                        actionLabel(title: "Начать работу", systemImage: "play.circle.fill", color: AppTheme.accentLight)
                    }
                case "in_progress":
                    Button {
                        Haptics.medium()
                        onAction(.finish)
                    } label: {
                        actionLabel(title: "Завершить", systemImage: "flag.checkered", color: AppTheme.accent)
                    }
                default:
                    EmptyView()
                }
            }
        }
    }

    private func actionLabel(title: String, systemImage: String, color: Color) -> some View {
        HStack(spacing: 6) {
            Image(systemName: systemImage)
                .font(.system(size: 13))
            Text(title)
                .font(.system(size: 14, weight: .semibold))
        }
        .foregroundColor(.white)
        .frame(maxWidth: .infinity)
        .padding(.vertical, 11)
        .background(color)
        .cornerRadius(AppTheme.radiusS)
    }
}

@MainActor
final class WorkerRequestsViewModel: ObservableObject {
    @Published var requests: [WorkerRequestItem] = []
    @Published var isLoading = false
    @Published var toast: Toast?

    weak var session: SessionViewModel?

    func attach(session: SessionViewModel) {
        self.session = session
    }

    func load() async {
        guard let token = session?.accessToken else {
            toast = Toast("Требуется авторизация", style: .error)
            return
        }
        isLoading = true
        defer { isLoading = false }
        do {
            let response = try await APIClient.shared.getWorkerRequests(accessToken: token)
            requests = response.data
        } catch {
            toast = Toast(error.localizedDescription, style: .error)
        }
    }

    func perform(_ action: WorkerRequestAction, on req: WorkerRequestItem) async {
        guard let token = session?.accessToken else { return }
        do {
            switch action {
            case .accept:
                _ = try await APIClient.shared.acceptWorkerRequest(id: req.id, accessToken: token)
                toast = Toast("Заявка принята", style: .success)
            case .start:
                _ = try await APIClient.shared.updateWorkerRequestStatus(id: req.id, status: "in_progress", accessToken: token)
                toast = Toast("Работа начата", style: .success)
            case .finish:
                _ = try await APIClient.shared.updateWorkerRequestStatus(id: req.id, status: "done", accessToken: token)
                toast = Toast("Работа завершена", style: .success)
            case .cancel:
                _ = try await APIClient.shared.cancelWorkerRequest(id: req.id, accessToken: token)
                toast = Toast("Заявка отменена", style: .success)
            }
            Haptics.success()
            await load()
        } catch {
            Haptics.error()
            toast = Toast(error.localizedDescription, style: .error)
        }
    }
}

#Preview {
    NavigationStack {
        WorkerRequestsView()
            .environmentObject(SessionViewModel())
    }
}
