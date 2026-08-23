import SwiftUI
import Combine

struct MyWorkerRequestsView: View {
    @EnvironmentObject private var session: SessionViewModel
    @StateObject private var viewModel = MyWorkerRequestsViewModel()
    @State private var selectedForReview: WorkerRequestItem?
    @State private var appeared = false

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            ScrollView {
                LazyVStack(spacing: 10) {
                    if viewModel.isLoading && viewModel.requests.isEmpty {
                        SkeletonList(count: 3)
                    } else if viewModel.requests.isEmpty {
                        EmptyStateView(
                            icon: "tray",
                            title: "Нет заявок",
                            subtitle: "Вы пока не вызывали мастеров"
                        )
                        .padding(.top, 60)
                    } else {
                        ForEach(Array(viewModel.requests.enumerated()), id: \.element.id) { index, req in
                            MyRequestCard(
                                request: req,
                                onCancel: (req.status == "pending" || req.status == "accepted")
                                    ? { Task { await viewModel.cancel(req) } } : nil,
                                onReview: (req.status == "done" && req.reviewRating == nil)
                                    ? { selectedForReview = req } : nil
                            )
                            .transition(.opacity.combined(with: .scale(scale: 0.97)))
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 12)
                            .animation(
                                .spring(response: 0.35, dampingFraction: 0.85).delay(Double(index) * 0.03),
                                value: appeared
                            )
                        }
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
                .animation(.easeInOut(duration: 0.25), value: viewModel.requests.map(\.status))
            }
            .scrollIndicators(.hidden)
            .refreshable { await viewModel.load() }
        }
        .navigationTitle("Мои заявки")
        .navigationBarTitleDisplayMode(.inline)
        .toast($viewModel.toast)
        .onAppear { viewModel.attach(session: session) }
        .task {
            await viewModel.load()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                appeared = true
            }
        }
        .sheet(item: $selectedForReview) { req in
            ReviewSheet(request: req) { rating, text in
                await viewModel.submitReview(req, rating: rating, text: text)
                selectedForReview = nil
            }
        }
    }
}

// MARK: - StatusBadge

struct StatusBadge: View {
    let status: String
    let label: String

    private var color: Color {
        switch status {
        case "pending":     return AppTheme.warning
        case "accepted":    return AppTheme.accent
        case "in_progress": return AppTheme.accentLight
        case "done":        return AppTheme.success
        case "cancelled":   return AppTheme.danger
        default:            return AppTheme.textSecondary
        }
    }

    var body: some View {
        Text(label)
            .font(.system(size: 10, weight: .bold))
            .foregroundColor(color)
            .tracking(0.5)
            .textCase(.uppercase)
            .padding(.horizontal, 8)
            .padding(.vertical, 3)
            .background(color.opacity(0.12))
            .cornerRadius(6)
    }
}

// MARK: - MyRequestCard

private struct MyRequestCard: View {
    let request: WorkerRequestItem
    let onCancel: (() -> Void)?
    let onReview: (() -> Void)?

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
                        .lineLimit(3)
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

                if let rating = request.reviewRating {
                    HStack(spacing: 3) {
                        ForEach(0..<5, id: \.self) { i in
                            Image(systemName: i < rating ? "star.fill" : "star")
                                .font(.system(size: 10))
                                .foregroundColor(AppTheme.warning)
                        }
                        if let text = request.reviewText, !text.isEmpty {
                            Text("· \(text)")
                                .font(.system(size: 11))
                                .foregroundColor(AppTheme.textSecondary)
                                .lineLimit(2)
                        }
                    }
                }

                Divider().background(AppTheme.divider)

                HStack(spacing: 8) {
                    HStack(spacing: 4) {
                        Image(systemName: "calendar")
                            .font(.system(size: 10))
                        Text(formatDate(request.createdAt))
                            .font(.system(size: 11))
                    }
                    .foregroundColor(AppTheme.textSecondary)
                    Spacer()
                    if let onReview = onReview {
                        Button(action: onReview) {
                            HStack(spacing: 4) {
                                Image(systemName: "star.fill")
                                    .font(.system(size: 10))
                                Text("Оценить")
                                    .font(.system(size: 12, weight: .semibold))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 10)
                            .padding(.vertical, 6)
                            .background(AppTheme.accentGradient)
                            .cornerRadius(6)
                        }
                    }
                    if let onCancel = onCancel {
                        Button(action: onCancel) {
                            Text("Отменить")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(AppTheme.danger)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(AppTheme.danger.opacity(0.10))
                                .cornerRadius(6)
                        }
                    }
                }
            }
        }
    }

    private func formatDate(_ ts: Int) -> String {
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "d MMM, HH:mm"
        return f.string(from: Date(timeIntervalSince1970: TimeInterval(ts)))
    }
}

// MARK: - ReviewSheet

struct ReviewSheet: View {
    let request: WorkerRequestItem
    let onSubmit: (Int, String?) async -> Void

    @State private var rating: Int = 5
    @State private var text: String = ""
    @State private var isSubmitting = false
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                VStack(spacing: 20) {
                    VStack(spacing: 6) {
                        Text("Как прошла работа?")
                            .font(.system(size: 18, weight: .semibold))
                            .foregroundColor(AppTheme.textPrimary)
                        Text("Оставьте оценку и комментарий")
                            .font(.system(size: 13))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    .padding(.top, 24)

                    RatingStarsInput(rating: $rating)
                        .padding(.vertical, 8)

                    TextField(
                        "",
                        text: $text,
                        prompt: Text("Комментарий (необязательно)").foregroundColor(AppTheme.textTertiary),
                        axis: .vertical
                    )
                    .font(.system(size: 14))
                    .foregroundColor(AppTheme.textPrimary)
                    .tint(AppTheme.accent)
                    .lineLimit(3...6)
                    .padding(12)
                    .background(AppTheme.card)
                    .cornerRadius(AppTheme.radiusM)
                    .overlay(
                        RoundedRectangle(cornerRadius: AppTheme.radiusM)
                            .stroke(AppTheme.cardBorder.opacity(0.5), lineWidth: 0.5)
                    )
                    .padding(.horizontal, 20)

                    AppButton(
                        title: "Оставить отзыв",
                        isLoading: isSubmitting,
                        style: .primary
                    ) {
                        Task {
                            isSubmitting = true
                            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
                            await onSubmit(rating, trimmed.isEmpty ? nil : trimmed)
                            isSubmitting = false
                        }
                    }
                    .padding(.horizontal, 20)

                    Spacer()
                }
            }
            .navigationTitle("Отзыв")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Отмена") { dismiss() }
                        .foregroundColor(AppTheme.accent)
                }
            }
        }
    }
}

struct RatingStarsInput: View {
    @Binding var rating: Int

    var body: some View {
        HStack(spacing: 10) {
            ForEach(1...5, id: \.self) { i in
                Button {
                    Haptics.light()
                    withAnimation(.spring(response: 0.3, dampingFraction: 0.7)) {
                        rating = i
                    }
                } label: {
                    Image(systemName: i <= rating ? "star.fill" : "star")
                        .font(.system(size: 30))
                        .foregroundColor(i <= rating ? AppTheme.warning : AppTheme.textTertiary)
                }
            }
        }
    }
}

// MARK: - ViewModel

@MainActor
final class MyWorkerRequestsViewModel: ObservableObject {
    @Published var requests: [WorkerRequestItem] = []
    @Published var isLoading: Bool = false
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

    func cancel(_ req: WorkerRequestItem) async {
        guard let token = session?.accessToken else { return }
        do {
            _ = try await APIClient.shared.cancelWorkerRequest(id: req.id, accessToken: token)
            Haptics.success()
            toast = Toast("Заявка отменена", style: .success)
            await load()
        } catch {
            Haptics.error()
            toast = Toast(error.localizedDescription, style: .error)
        }
    }

    func submitReview(_ req: WorkerRequestItem, rating: Int, text: String?) async {
        guard let token = session?.accessToken else { return }
        do {
            _ = try await APIClient.shared.reviewWorkerRequest(id: req.id, rating: rating, text: text, accessToken: token)
            Haptics.success()
            toast = Toast("Спасибо за отзыв!", style: .success)
            await load()
        } catch {
            Haptics.error()
            toast = Toast(error.localizedDescription, style: .error)
        }
    }
}

#Preview {
    NavigationStack {
        MyWorkerRequestsView()
    }
    .environmentObject(SessionViewModel())
}
