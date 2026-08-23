import Foundation
import Combine

@MainActor
final class ChairmanEventsViewModel: ObservableObject {
    @Published var events: [EventItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var actionMessage: String?

    private let apiClient: APIClient

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }

    func load(session: SessionViewModel) async {
        guard let token = session.accessToken else { return }
        isLoading = true
        errorMessage = nil
        do {
            let response = try await apiClient.getChairmanEvents(accessToken: token)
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

    func createEvent(session: SessionViewModel, role: String, title: String, description: String, datetime: Int?) async -> Bool {
        guard let token = session.accessToken else { return false }
        let req = CreateEventRequest(role: role, title: title, description: description, datetime: datetime)
        do {
            let response = try await apiClient.createChairmanEvent(accessToken: token, request: req)
            if response.success {
                await load(session: session)
                return true
            }
            actionMessage = response.message ?? "Ошибка"
        } catch {
            actionMessage = error.localizedDescription
        }
        return false
    }

    func deleteEvent(session: SessionViewModel, id: String) async {
        guard let token = session.accessToken else { return }
        do {
            _ = try await apiClient.deleteChairmanEvent(accessToken: token, id: id)
            events.removeAll { $0.id == id }
        } catch {
            actionMessage = error.localizedDescription
        }
    }
}
