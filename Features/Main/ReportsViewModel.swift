import Foundation
import Combine

@MainActor
final class ReportsViewModel: ObservableObject {
    @Published var reports: [ReportItem] = []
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
    
    func loadReports() async {
        guard let session = session,
              let accessToken = session.accessToken else {
            errorMessage = "Сессия недоступна"
            return
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            let response = try await apiClient.getReports(accessToken: accessToken)
            
            if response.success, let reports = response.data {
                self.reports = reports
            } else {
                errorMessage = response.message ?? "Не удалось загрузить отчеты"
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
                            let response = try await apiClient.getReports(accessToken: newAccessToken)
                            if response.success, let reports = response.data {
                                self.reports = reports
                            } else {
                                errorMessage = response.message ?? "Не удалось загрузить отчеты"
                            }
                        } catch {
                            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Ошибка загрузки отчетов"
                        }
                    }
                } else {
                    errorMessage = "Сессия истекла. Пожалуйста, войдите снова"
                }
            } else {
                errorMessage = error.errorDescription ?? "Ошибка загрузки отчетов"
            }
        } catch {
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Ошибка загрузки отчетов"
        }
        
        isLoading = false
    }
    
    func refresh() async {
        await loadReports()
    }
}




