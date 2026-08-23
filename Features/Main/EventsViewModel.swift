import Foundation
import Combine

@MainActor
final class EventsViewModel: ObservableObject {
    @Published var events: [EventItem] = []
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
    
    func loadEvents() async {
        if DemoMode.shared.isActive {
            events = DemoMode.mockEvents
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
            let response = try await apiClient.getEvents(accessToken: accessToken)
            
            if response.success, let events = response.data {
                self.events = events
            } else {
                errorMessage = response.message ?? "Не удалось загрузить события"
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
                            let response = try await apiClient.getEvents(accessToken: newAccessToken)
                            if response.success, let events = response.data {
                                self.events = events
                            } else {
                                errorMessage = response.message ?? "Не удалось загрузить события"
                            }
                        } catch {
                            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Ошибка загрузки событий"
                        }
                    }
                } else {
                    errorMessage = "Сессия истекла. Пожалуйста, войдите снова"
                }
            } else {
                errorMessage = error.errorDescription ?? "Ошибка загрузки событий"
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Ошибка загрузки событий"
        }
        
        isLoading = false
    }
    
    func refresh() async {
        await loadEvents()
    }
}



