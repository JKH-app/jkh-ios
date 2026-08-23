import Foundation
import Combine

@MainActor
final class ChangePasswordViewModel: ObservableObject {
    @Published var oldPassword: String = ""
    @Published var newPassword: String = ""
    @Published var confirmPassword: String = ""
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var isSuccess: Bool = false
    
    private let apiClient: APIClient
    private var session: SessionViewModel?

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }
    
    func attach(session: SessionViewModel) {
        self.session = session
    }
    
    func changePassword() async {
        guard !oldPassword.isEmpty, !newPassword.isEmpty else {
            errorMessage = "Все поля обязательны"
            return
        }
        
        guard newPassword.count >= 6 else {
            errorMessage = "Пароль должен содержать минимум 6 символов"
            return
        }
        
        guard newPassword == confirmPassword else {
            errorMessage = "Пароли не совпадают"
            return
        }
        
        guard let session = session,
              let accessToken = session.accessToken else {
            errorMessage = "Токен доступа отсутствует"
            return
        }
        
        isLoading = true
        errorMessage = nil
        isSuccess = false
        
        do {
            let response = try await apiClient.updatePassword(
                accessToken: accessToken,
                oldPassword: oldPassword,
                newPassword: newPassword
            )
            
            if response.success {
                isSuccess = true
                errorMessage = nil
            } else {
                errorMessage = response.message ?? "Не удалось изменить пароль"
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось изменить пароль"
        }
        
        isLoading = false
    }
}

