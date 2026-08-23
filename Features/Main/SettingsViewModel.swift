import Foundation
import SwiftUI
import Combine

@MainActor
final class SettingsViewModel: ObservableObject {
    @AppStorage("notificationsEnabled") var notificationsEnabled: Bool = true {
        willSet { objectWillChange.send() }
    }
    
    @AppStorage("isDarkMode") var isDarkMode: Bool = false {
        willSet { objectWillChange.send() }
    }
    
    // Переключение темы через цветовую схему
    var colorScheme: ColorScheme? {
        isDarkMode ? .dark : .light
    }
}

