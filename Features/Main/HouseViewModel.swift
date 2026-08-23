import Foundation
import Combine

@MainActor
final class HouseViewModel: ObservableObject {
    @Published var jkInfo: JkInfo?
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
    
    func loadJkInfo() async {
        guard let session = session,
              let accessToken = session.accessToken else {
            errorMessage = "Сессия недоступна"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            let response = try await apiClient.getProfileInfo(accessToken: accessToken)
            
            if response.success, let user = response.user, let userJkInfo = user.jk_info {
                // Конвертируем UserJkInfo в JkInfo
                let chairman: JkChairman? = userJkInfo.chairman.map {
                    JkChairman(id: $0.id, name: $0.name, email: $0.email, phone: nil)
                }
                
                self.jkInfo = JkInfo(
                    id: userJkInfo.id,
                    name: userJkInfo.name,
                    address: userJkInfo.address,
                    created_at: nil,
                    chairman: chairman,
                    residents_count: nil
                )
            } else if response.success, let user = response.user, user.jk_id == nil {
                // Пользователь не привязан к ЖК
                self.jkInfo = nil
            } else {
                errorMessage = response.message ?? "Не удалось загрузить информацию о доме"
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
                            let response = try await apiClient.getProfileInfo(accessToken: newAccessToken)
                            if response.success, let user = response.user, let userJkInfo = user.jk_info {
                                let chairman: JkChairman? = userJkInfo.chairman.map {
                                    JkChairman(id: $0.id, name: $0.name, email: $0.email, phone: nil)
                                }
                                self.jkInfo = JkInfo(
                                    id: userJkInfo.id,
                                    name: userJkInfo.name,
                                    address: userJkInfo.address,
                                    created_at: nil,
                                    chairman: chairman,
                                    residents_count: nil
                                )
                            }
                        } catch {
                            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Ошибка загрузки информации"
                        }
                    }
                } else {
                    errorMessage = "Сессия истекла. Пожалуйста, войдите снова"
                }
            } else {
                errorMessage = error.errorDescription ?? "Ошибка загрузки информации"
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Ошибка загрузки информации"
        }
        
        isLoading = false
    }
    
    func refresh() async {
        await loadJkInfo()
    }
}

