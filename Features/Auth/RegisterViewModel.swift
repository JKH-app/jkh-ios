import Foundation
import Combine

@MainActor
final class RegisterViewModel: ObservableObject {
    @Published var name: String = ""
    @Published var email: String = ""
    @Published var password: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var isRegistered: Bool = false

    private let apiClient: APIClient
    private var session: SessionViewModel?

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }
    
    func attach(session: SessionViewModel) {
        self.session = session
    }

    func register() async {
        guard !name.isEmpty, !email.isEmpty, !password.isEmpty else {
            errorMessage = "Все поля обязательны"
            return
        }
        
        guard email.contains("@") && email.contains(".") else {
            errorMessage = "Введите корректный email"
            return
        }
        
        guard password.count >= 6 else {
            errorMessage = "Пароль должен содержать минимум 6 символов"
            return
        }

        guard let session else {
            errorMessage = "Сессия недоступна"
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            let response = try await apiClient.register(email: email, password: password, name: name)
            
            guard response.success else {
                errorMessage = response.message ?? "Не удалось зарегистрироваться"
                isLoading = false
                return
            }
            
            // После успешной регистрации автоматически входим
            let loginResponse = try await apiClient.login(email: email, password: password)
            
            guard loginResponse.success,
                  let accessToken = loginResponse.access_token,
                  let refreshToken = loginResponse.refresh_token else {
                errorMessage = loginResponse.message ?? "Регистрация успешна, но не удалось войти"
                isLoading = false
                return
            }
            
            // Получаем информацию о пользователе
            let profileResponse = try await apiClient.getProfileInfo(accessToken: accessToken)
            if let user = profileResponse.user {
                session.signIn(user: user, accessToken: accessToken, refreshToken: refreshToken)
                isRegistered = true
            } else {
                errorMessage = "Не удалось получить информацию о пользователе"
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось зарегистрироваться"
        }

        isLoading = false
    }
}

