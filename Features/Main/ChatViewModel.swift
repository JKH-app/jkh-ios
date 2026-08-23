import Foundation
import Combine

@MainActor
final class ChatViewModel: ObservableObject {
    @Published var messages: [ChatMessage] = []
    @Published var isLoading: Bool = false
    @Published var errorMessage: String?
    @Published var inputText: String = ""
    
    private let apiClient: APIClient
    private var session: SessionViewModel?
    private var chatHistory: [ChatHistoryItem] = []
    
    private static func historyStorageKey(for userId: String) -> String {
        return "chatHistory_\(userId)"
    }
    
    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
    }
    
    func attach(session: SessionViewModel) {
        self.session = session
        loadHistory()
    }
    
    private func loadHistory() {
        guard let userId = session?.user?.id else {
            return
        }
        
        let storageKey = Self.historyStorageKey(for: userId)
        
        if let data = UserDefaults.standard.data(forKey: storageKey),
           let decodedHistory = try? JSONDecoder().decode([ChatMessage].self, from: data) {
            self.messages = decodedHistory
            
            // Восстанавливаем историю для API
            chatHistory = decodedHistory.compactMap { message in
                ChatHistoryItem(role: message.role, content: message.content)
            }
        }
    }
    
    private func saveHistory() {
        guard let userId = session?.user?.id else {
            return
        }
        
        let storageKey = Self.historyStorageKey(for: userId)
        
        if let encoded = try? JSONEncoder().encode(messages) {
            UserDefaults.standard.set(encoded, forKey: storageKey)
        }
    }
    
    func sendMessage() async {
        let messageText = inputText.trimmingCharacters(in: .whitespacesAndNewlines)
        
        guard !messageText.isEmpty, !isLoading else {
            return
        }
        
        guard let session = session,
              let accessToken = session.accessToken else {
            errorMessage = "Сессия недоступна"
            return
        }
        
        // Добавляем сообщение пользователя
        let userMessage = ChatMessage(role: "user", content: messageText)
        messages.append(userMessage)
        inputText = ""
        errorMessage = nil
        isLoading = true
        
        // Сохраняем историю
        saveHistory()
        
        // Добавляем в историю для API (ограничиваем последними 6 сообщениями)
        chatHistory.append(ChatHistoryItem(role: "user", content: messageText))
        let limitedHistory = Array(chatHistory.suffix(6))
        
        do {
            let response = try await apiClient.sendChatMessage(
                accessToken: accessToken,
                message: messageText,
                history: limitedHistory
            )
            
            isLoading = false
            
            if response.success, let assistantMessage = response.message {
                let assistantChatMessage = ChatMessage(
                    role: "assistant",
                    content: assistantMessage,
                    sources: response.sources
                )
                messages.append(assistantChatMessage)
                
                // Обновляем историю
                chatHistory.append(ChatHistoryItem(role: "assistant", content: assistantMessage))
                saveHistory()
            } else {
                let error = response.error ?? "Произошла ошибка"
                errorMessage = error
                let errorMessageObj = ChatMessage(role: "assistant", content: error)
                messages.append(errorMessageObj)
                saveHistory()
            }
        } catch let error as APIError {
            isLoading = false
            
            // Если токен истек, пытаемся обновить его
            if case .server(let statusCode, let message) = error,
               statusCode == 401 || (message?.lowercased().contains("token") ?? false) {
                if await session.refreshAccessToken() {
                    // Повторяем запрос с новым токеном
                    if let newAccessToken = session.accessToken {
                        do {
                            let response = try await apiClient.sendChatMessage(
                                accessToken: newAccessToken,
                                message: messageText,
                                history: limitedHistory
                            )
                            
                            if response.success, let assistantMessage = response.message {
                                let assistantChatMessage = ChatMessage(
                                    role: "assistant",
                                    content: assistantMessage,
                                    sources: response.sources
                                )
                                messages.append(assistantChatMessage)
                                chatHistory.append(ChatHistoryItem(role: "assistant", content: assistantMessage))
                                saveHistory()
                            } else {
                                let error = response.error ?? "Произошла ошибка"
                                errorMessage = error
                                let errorMessageObj = ChatMessage(role: "assistant", content: error)
                                messages.append(errorMessageObj)
                                saveHistory()
                            }
                        } catch {
                            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Ошибка отправки сообщения"
                            let errorMessageObj = ChatMessage(role: "assistant", content: errorMessage ?? "Ошибка")
                            messages.append(errorMessageObj)
                            saveHistory()
                        }
                    }
                } else {
                    errorMessage = "Сессия истекла. Пожалуйста, войдите снова"
                }
            } else {
                errorMessage = error.errorDescription ?? "Ошибка отправки сообщения"
                let errorMessageObj = ChatMessage(role: "assistant", content: errorMessage ?? "Ошибка")
                messages.append(errorMessageObj)
                saveHistory()
            }
        } catch {
            isLoading = false
            errorMessage = (error as? LocalizedError)?.errorDescription ?? "Ошибка отправки сообщения"
            let errorMessageObj = ChatMessage(role: "assistant", content: errorMessage ?? "Ошибка")
            messages.append(errorMessageObj)
            saveHistory()
        }
    }
    
    func clearHistory() {
        messages = []
        chatHistory = []
        
        guard let userId = session?.user?.id else {
            return
        }
        
        let storageKey = Self.historyStorageKey(for: userId)
        UserDefaults.standard.removeObject(forKey: storageKey)
    }
}

