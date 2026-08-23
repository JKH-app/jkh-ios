import Foundation
import Combine

@MainActor
final class ProfileViewModel: ObservableObject {
    @Published var name: String = ""
    @Published var email: String = ""
    @Published var phone: String = ""
    @Published var notificationsEnabled: Bool = true
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    
    private let apiClient: APIClient
    private var session: SessionViewModel?

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }
    
    func attach(session: SessionViewModel) {
        self.session = session
        loadFromSession()
    }
    
    func loadFromSession() {
        if let user = session?.user {
            self.name = user.name
            self.email = user.email
            self.phone = user.phone ?? ""
            self.notificationsEnabled = user.notifications_enabled ?? true
        }
    }
    
    func loadProfile() {
        guard let session = session,
              let accessToken = session.accessToken else {
            errorMessage = "Токен доступа отсутствует"
            return
        }
        
        Task {
            isLoading = true
            errorMessage = nil
            
            do {
                let response = try await apiClient.getProfileInfo(accessToken: accessToken)
                
                if response.success, let user = response.user {
                    self.name = user.name
                    self.email = user.email
                    self.phone = user.phone ?? ""
                    self.notificationsEnabled = user.notifications_enabled ?? true
                    session.updateUser(user)
                } else {
                    errorMessage = response.message ?? "Не удалось загрузить профиль"
                }
            } catch {
                errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось загрузить профиль"
            }
            
            isLoading = false
        }
    }
    
    func updateProfile() async {
        guard let session = session,
              let accessToken = session.accessToken else {
            errorMessage = "Токен доступа отсутствует"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            let request = ProfileUpdateRequest(
                name: name.isEmpty ? nil : name,
                phone: phone.isEmpty ? nil : phone,
                avatar: nil,
                notifications_enabled: notificationsEnabled
            )
            
            let response = try await apiClient.updateProfile(accessToken: accessToken, request: request)
            
            if response.success, let user = response.user {
                session.updateUser(user)
                errorMessage = nil
            } else {
                errorMessage = response.message ?? "Не удалось обновить профиль"
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Не удалось обновить профиль"
        }
        
        isLoading = false
    }
}

