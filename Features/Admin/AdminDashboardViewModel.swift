import Foundation
import Combine

@MainActor
final class AdminDashboardViewModel: ObservableObject {
    @Published var stats: AdminStatsData?
    @Published var isLoading = false
    @Published var errorMessage: String?

    private let apiClient: APIClient

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }

    func load(session: SessionViewModel) async {
        guard let token = session.accessToken else { return }
        isLoading = true
        errorMessage = nil
        do {
            let response = try await apiClient.getAdminDashboard(accessToken: token)
            stats = response.data
            if !response.success { errorMessage = response.message ?? "Ошибка загрузки" }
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
