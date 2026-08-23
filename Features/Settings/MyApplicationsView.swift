import SwiftUI
import Combine

struct MyApplicationsView: View {
    @EnvironmentObject private var session: SessionViewModel
    @StateObject private var viewModel = MyApplicationsViewModel()
    @Environment(\.dismiss) private var dismiss
    @State private var appeared = false

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            content
        }
        .navigationTitle("Мои заявки")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            viewModel.attach(session: session)
            Task { await viewModel.loadApplications() }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                appeared = true
            }
        }
        .refreshable {
            await viewModel.loadApplications()
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.applications.isEmpty {
            ScrollView { SkeletonList(count: 3) }
        } else if let error = viewModel.errorMessage {
            VStack(spacing: 14) {
                ZStack {
                    Circle().fill(AppTheme.danger.opacity(0.10))
                        .frame(width: 88, height: 88)
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 30))
                        .foregroundColor(AppTheme.danger)
                }
                Text(error)
                    .font(.system(size: 13))
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                AppButton(title: "Повторить", style: .secondary) {
                    Task { await viewModel.loadApplications() }
                }
                .frame(maxWidth: 180)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if viewModel.applications.isEmpty {
            EmptyStateView(
                icon: "doc.text",
                title: "Нет заявок",
                subtitle: "У вас пока нет поданных заявок"
            )
        } else {
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(Array(viewModel.applications.enumerated()), id: \.element.id) { index, application in
                        ApplicationCard(application: application)
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 12)
                            .animation(
                                .spring(response: 0.35, dampingFraction: 0.85).delay(Double(index) * 0.03),
                                value: appeared
                            )
                    }
                }
                .padding(.horizontal, 20)
                .padding(.top, 16)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
        }
    }
}

struct ApplicationCard: View {
    let application: ApplicationItem

    var statusColor: Color {
        switch application.status {
        case "approved": return AppTheme.success
        case "rejected": return AppTheme.danger
        case "pending":  return AppTheme.warning
        default:         return AppTheme.textSecondary
        }
    }

    var body: some View {
        AppCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top) {
                    VStack(alignment: .leading, spacing: 4) {
                        if let jkName = application.jkName {
                            Text(jkName)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundColor(AppTheme.textPrimary)
                                .multilineTextAlignment(.leading)
                                .lineLimit(2)
                        }
                        Text(application.propertyTypeLabel)
                            .font(.system(size: 12))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    Spacer()
                    AppBadge(text: application.statusLabel, color: statusColor)
                }

                Divider().background(AppTheme.divider)

                VStack(alignment: .leading, spacing: 6) {
                    detailRow(label: "Роль", value: application.ownerTypeLabel)

                    if let apartment = application.apartment, !apartment.isEmpty {
                        detailRow(label: "Квартира", value: apartment)
                    }

                    if let createdAt = application.createdAt {
                        detailRow(label: "Подана", value: formatDate(createdAt))
                    }

                    if let rejectionReason = application.rejectionReason, !rejectionReason.isEmpty {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("ПРИЧИНА ОТКАЗА")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(AppTheme.textSecondary)
                                .tracking(0.8)
                            Text(rejectionReason)
                                .font(.system(size: 13))
                                .foregroundColor(AppTheme.danger)
                                .multilineTextAlignment(.leading)
                        }
                        .padding(.top, 4)
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(AppTheme.danger.opacity(0.06))
                        .cornerRadius(AppTheme.radiusS)
                    }
                }
            }
        }
    }

    private func detailRow(label: String, value: String) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Text(label)
                .font(.system(size: 12))
                .foregroundColor(AppTheme.textSecondary)
            Spacer()
            Text(value)
                .font(.system(size: 12, weight: .medium))
                .foregroundColor(AppTheme.textPrimary)
                .multilineTextAlignment(.trailing)
        }
    }

    private func formatDate(_ timestamp: Int) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp))
        let formatter = DateFormatter()
        formatter.dateStyle = .medium
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: date)
    }
}

@MainActor
final class MyApplicationsViewModel: ObservableObject {
    @Published var applications: [ApplicationItem] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?

    private var session: SessionViewModel?

    func attach(session: SessionViewModel) {
        self.session = session
    }

    func loadApplications() async {
        guard let accessToken = session?.accessToken else {
            errorMessage = "Требуется авторизация"
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            let response = try await APIClient.shared.getApplications(accessToken: accessToken)

            if response.success, let data = response.data {
                self.applications = data.map { ApplicationItem(from: $0) }
            } else {
                self.errorMessage = response.message ?? "Не удалось загрузить заявки"
            }
        } catch {
            self.errorMessage = "Ошибка загрузки: \(error.localizedDescription)"
        }

        isLoading = false
    }
}

struct ApplicationItem: Identifiable {
    let id: String
    let jkId: String
    let jkName: String?
    let propertyType: String
    let propertyTypeLabel: String
    let ownerType: String
    let ownerTypeLabel: String
    let apartment: String?
    let status: String
    let statusLabel: String
    let rejectionReason: String?
    let createdAt: Int?

    init(from data: ApplicationResponseData) {
        self.id = data.id
        self.jkId = data.jk_id
        self.jkName = data.jk_name
        self.propertyType = data.property_type
        self.propertyTypeLabel = data.property_type_label ?? data.property_type
        self.ownerType = data.owner_type
        self.ownerTypeLabel = data.owner_type_label ?? data.owner_type
        self.apartment = data.apartment
        self.status = data.status
        self.statusLabel = data.status_label ?? data.status
        self.rejectionReason = data.rejection_reason
        self.createdAt = data.created_at
    }
}

#Preview {
    NavigationStack {
        MyApplicationsView()
            .environmentObject(SessionViewModel())
    }
}
