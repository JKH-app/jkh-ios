import Foundation
import Combine

@MainActor
final class AdminUsersViewModel: ObservableObject {
    @Published var users: [AdminUserItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var actionMessage: String?
    @Published var searchText = ""

    private let apiClient: APIClient

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }

    var filtered: [AdminUserItem] {
        if searchText.isEmpty { return users }
        return users.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.email.localizedCaseInsensitiveContains(searchText)
        }
    }

    func load(session: SessionViewModel) async {
        guard let token = session.accessToken else { return }
        isLoading = true
        errorMessage = nil
        do {
            let response = try await apiClient.getAdminUsers(accessToken: token)
            users = response.data ?? []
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

    func deleteUser(session: SessionViewModel, id: String) async {
        guard let token = session.accessToken else { return }
        do {
            let response = try await apiClient.deleteAdminUser(accessToken: token, id: id)
            if response.success {
                users.removeAll { $0.id == id }
                actionMessage = "Пользователь удалён"
            }
        } catch {
            actionMessage = error.localizedDescription
        }
    }

    func updateUserRole(session: SessionViewModel, id: String, role: String) async {
        guard let token = session.accessToken else { return }
        let req = AdminUpdateUserRequest(name: nil, email: nil, phone: nil, role: role)
        do {
            let response = try await apiClient.updateAdminUser(accessToken: token, id: id, request: req)
            if response.success {
                await load(session: session)
                actionMessage = "Роль обновлена"
            }
        } catch {
            actionMessage = error.localizedDescription
        }
    }
}
