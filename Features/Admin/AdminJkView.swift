import SwiftUI
import Combine

struct AdminJkView: View {
    @EnvironmentObject private var session: SessionViewModel
    @StateObject private var viewModel = AdminJkViewModel()

    private let accent = Color(red: 0.18, green: 0.35, blue: 0.85)

    var body: some View {
        NavigationView {
            Group {
                if viewModel.isLoading {
                    VStack { Spacer(); ProgressView(); Spacer() }
                } else if let errorMsg = viewModel.errorMessage, viewModel.complexes.isEmpty {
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
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if viewModel.complexes.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "building.2")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("Нет жилых комплексов")
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List(viewModel.complexes) { jk in
                        JkRowView(jk: jk)
                    }
                    .listStyle(.insetGrouped)
                    .refreshable { await viewModel.load(session: session) }
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Жилые комплексы")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Text("\(viewModel.complexes.count)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
        }
        .task { await viewModel.load(session: session) }
    }
}

@MainActor
final class AdminJkViewModel: ObservableObject {
    @Published var complexes: [AdminJkItem] = []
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
            let response = try await apiClient.getAdminJkList(accessToken: token)
            complexes = response.data ?? []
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

private struct JkRowView: View {
    let jk: AdminJkItem

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(jk.name)
                .font(.subheadline)
                .fontWeight(.semibold)
            Text(jk.address)
                .font(.caption)
                .foregroundColor(.secondary)

            HStack(spacing: 16) {
                Label("\(jk.residents_count ?? 0) жителей", systemImage: "person.3")
                    .font(.caption)
                    .foregroundColor(.secondary)
                if let pending = jk.pending_applications_count, pending > 0 {
                    Label("\(pending) заявок", systemImage: "clock.badge.exclamationmark")
                        .font(.caption)
                        .foregroundColor(.orange)
                }
            }

            if let chairman = jk.chairman {
                HStack(spacing: 6) {
                    Image(systemName: "person.badge.key.fill")
                        .font(.caption)
                        .foregroundColor(.blue)
                    Text(chairman.name)
                        .font(.caption)
                        .foregroundColor(.blue)
                }
            } else {
                HStack(spacing: 6) {
                    Image(systemName: "person.badge.key")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Text("Председатель не назначен")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
    }
}
