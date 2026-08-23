import Foundation
import Combine

@MainActor
final class NotificationsViewModel: ObservableObject {
    @Published var notifications: [EventItem] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    private let apiClient: APIClient
    private var session: SessionViewModel?
    
    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }
    
    func attach(session: SessionViewModel) {
        self.session = session
    }
    
    func loadNotifications() async {
        if DemoMode.shared.isActive {
            notifications = DemoMode.mockNotifications
            return
        }

        guard let session = session,
              let accessToken = session.accessToken else {
            errorMessage = "Сессия недоступна"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            let response = try await apiClient.getNotifications(accessToken: accessToken)
            
            if response.success, let notifications = response.data {
                self.notifications = notifications
            } else {
                errorMessage = response.message ?? "Не удалось загрузить уведомления"
            }
        } catch let error as APIError {
            // Если токен истек, пытаемся обновить его
            if case .server(let statusCode, let message) = error,
               statusCode == 401 || (message?.lowercased().contains("token") ?? false) {
                // Пытаемся обновить токен
                if await session.refreshAccessToken() {
                    // Повторяем запрос с новым токеном
                    if let newAccessToken = session.accessToken {
                        do {
                            let response = try await apiClient.getNotifications(accessToken: newAccessToken)
                            if response.success, let notifications = response.data {
                                self.notifications = notifications
                            } else {
                                errorMessage = response.message ?? "Не удалось загрузить уведомления"
                            }
                        } catch {
                            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Ошибка загрузки уведомлений"
                        }
                    }
                } else {
                    errorMessage = "Сессия истекла. Пожалуйста, войдите снова"
                }
            } else {
                errorMessage = error.errorDescription ?? "Ошибка загрузки уведомлений"
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Ошибка загрузки уведомлений"
        }
        
        isLoading = false
    }
    
    func refresh() async {
        await loadNotifications()
    }
}



