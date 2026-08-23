import SwiftUI
import Combine

struct AdminEventsView: View {
    @EnvironmentObject private var session: SessionViewModel
    @StateObject private var viewModel = AdminEventsViewModel()
    @State private var filterRole: String? = nil

    var filtered: [AdminEventItem] {
        guard let f = filterRole else { return viewModel.events }
        return viewModel.events.filter { $0.role == f }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    AdminFilterChip(label: "Все", isSelected: filterRole == nil) { filterRole = nil }
                    AdminFilterChip(label: "События", isSelected: filterRole == "event") { filterRole = "event" }
                    AdminFilterChip(label: "Уведомления", isSelected: filterRole == "notification") { filterRole = "notification" }
                }
                .padding(.horizontal)
                .padding(.vertical, 12)
                .background(Color(.systemGroupedBackground))

                if viewModel.isLoading {
                    Spacer(); ProgressView(); Spacer()
                } else if let errorMsg = viewModel.errorMessage, viewModel.events.isEmpty {
                    Spacer()
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 40))
                            .foregroundColor(.orange)
                        Text(errorMsg)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        Button("Повторить") {
                            Task { await viewModel.load(session: session) }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity)
                    Spacer()
                } else if filtered.isEmpty {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "calendar")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("Нет записей")
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                } else {
                    List(filtered) { event in
                        VStack(alignment: .leading, spacing: 6) {
                            HStack {
                                Text(event.role_label ?? event.role)
                                    .font(.caption)
                                    .padding(.horizontal, 8)
                                    .padding(.vertical, 2)
                                    .background((event.role == "event" ? Color.green : Color.purple).opacity(0.12))
                                    .foregroundColor(event.role == "event" ? .green : .purple)
                                    .cornerRadius(8)
                                Spacer()
                                if let jk = event.jk_name {
                                    Text(jk)
                                        .font(.caption2)
                                        .foregroundColor(.secondary)
                                }
                            }
                            Text(event.title ?? "")
                                .font(.subheadline)
                                .fontWeight(.semibold)
                            if let desc = event.description, !desc.isEmpty {
                                Text(desc)
                                    .font(.caption)
                                    .foregroundColor(.secondary)
                                    .lineLimit(2)
                            }
                            if let dt = event.datetime_formatted {
                                Text(dt)
                                    .font(.caption2)
                                    .foregroundColor(.secondary)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                    .listStyle(.insetGrouped)
                    .refreshable { await viewModel.load(session: session) }
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Все события")
            .navigationBarTitleDisplayMode(.large)
        }
        .task { await viewModel.load(session: session) }
    }
}

@MainActor
final class AdminEventsViewModel: ObservableObject {
    @Published var events: [AdminEventItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let apiClient: APIClient

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }

    func load(session: SessionViewModel) async {
        guard let token = session.accessToken else { return }
        isLoading = true
        do {
            let response = try await apiClient.getAdminEvents(accessToken: token)
            events = response.data ?? []
        } catch {
            if isUnauthorized(error) {
                if await session.refreshAccessToken() {
                    await load(session: session)
                } else {
                    errorMessage = error.localizedDescription
                }
            } else {
                errorMessage = error.localizedDescription
            }
        }
        isLoading = false
    }
}

private struct AdminFilterChip: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void
    private let accent = Color(red: 0.18, green: 0.35, blue: 0.85)

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.subheadline)
                .fontWeight(isSelected ? .semibold : .regular)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(isSelected ? accent : Color(.secondarySystemFill))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(20)
        }
    }
}
