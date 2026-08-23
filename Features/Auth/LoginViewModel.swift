import Foundation
import Combine

@MainActor
final class LoginViewModel: ObservableObject {
    @Published var email: String = ""
    @Published var password: String = ""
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

    func login() async {
        guard !email.isEmpty, !password.isEmpty else {
            errorMessage = "Email и пароль обязательны"
            return
        }
        
        guard email.contains("@") && email.contains(".") else {
            errorMessage = "Введите корректный email"
            return
        }

        guard let session else {
            errorMessage = "Сессия недоступна"
            return
        }

        isLoading = true
        errorMessage = nil

        do {
            let response = try await apiClient.login(email: email, password: password)
            
            guard response.success,
                  let accessToken = response.access_token,
                  let refreshToken = response.refresh_token else {
                errorMessage = response.message ?? "Не удалось войти"
                isLoading = false
                return
            }
            
            // Если пользователь не пришел в ответе, получаем его из профиля
            if let user = response.user {
                session.signIn(user: user, accessToken: accessToken, refreshToken: refreshToken)
            } else {
                // Получаем информацию о пользователе
                let profileResponse = try await apiClient.getProfileInfo(accessToken: accessToken)
                if let user = profileResponse.user {
                    session.signIn(user: user, accessToken: accessToken, refreshToken: refreshToken)
                } else {
                    errorMessage = "Не удалось получить информацию о пользователе"
                }
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось войти"
        }

        isLoading = false
    }
}

