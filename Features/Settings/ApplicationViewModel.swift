import Foundation
import Combine

@MainActor
final class ApplicationViewModel: ObservableObject {
    enum PropertyType: String, CaseIterable {
        case apartment = "Квартира"
        case privateHouse = "Частный дом"
        case parking = "Паркинг"
    }
    
    enum UserRole: String, CaseIterable {
        case owner = "Хозяин"
        case tenant = "Арендатор"
        case employee = "Сотрудник"
    }
    
    @Published var selectedPropertyType: PropertyType? = nil
    @Published var selectedAddress: String = ""
    @Published var selectedComplexId: String = ""
    @Published var apartmentNumber: String = ""
    @Published var selectedUserRole: UserRole? = nil
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var isSuccess: Bool = false
    
    private var session: SessionViewModel?
    
    func attach(session: SessionViewModel) {
        self.session = session
    }
    
    func selectPropertyType(_ type: PropertyType) {
        selectedPropertyType = type
        // Очищаем номер квартиры при смене типа
        if type != .apartment {
            apartmentNumber = ""
        }
    }
    
    func selectUserRole(_ role: UserRole) {
        selectedUserRole = role
    }
    
    func submit() async {
        guard let propertyType = selectedPropertyType else {
            errorMessage = "Выберите тип недвижимости"
            return
        }
        
        guard !selectedComplexId.isEmpty else {
            errorMessage = "Укажите адрес объекта"
            return
        }
        
        guard let userRole = selectedUserRole else {
            errorMessage = "Укажите, кем вы являетесь"
            return
        }
        
        // Если выбрана квартира, проверяем номер квартиры
        if propertyType == .apartment && apartmentNumber.trimmingCharacters(in: .whitespaces).isEmpty {
            errorMessage = "Укажите номер квартиры"
            return
        }
        
        guard let accessToken = session?.accessToken else {
            errorMessage = "Требуется авторизация"
            return
        }
        
        // "Сотрудник" не поддерживается в бэкенде, преобразуем в "owner"
        let ownerType: String
        switch userRole {
        case .owner:
            ownerType = "owner"
        case .tenant:
            ownerType = "tenant"
        case .employee:
            ownerType = "owner" // Бэкенд не поддерживает employee, используем owner
        }
        
        // Преобразуем тип недвижимости
        let propertyTypeValue: String
        switch propertyType {
        case .apartment:
            propertyTypeValue = "apartment"
        case .privateHouse:
            propertyTypeValue = "house"
        case .parking:
            propertyTypeValue = "parking"
        }
        
        isLoading = true
        errorMessage = nil
        
        do {
            let response = try await APIClient.shared.createApplication(
                accessToken: accessToken,
                jkId: selectedComplexId,
                propertyType: propertyTypeValue,
                ownerType: ownerType,
                apartment: propertyType == .apartment ? apartmentNumber.trimmingCharacters(in: .whitespaces) : nil
            )
            
            if response.success {
                isSuccess = true
            } else {
                errorMessage = response.message ?? "Ошибка при создании заявки"
            }
        } catch {
            errorMessage = "Ошибка при отправке заявки: \(error.localizedDescription)"
        }
        
        isLoading = false
    }
}

