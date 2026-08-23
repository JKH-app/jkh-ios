import Foundation

enum AppConfig {
    static let apiBaseURL: URL = {
        // To override per environment, create Debug.xcconfig / Release.xcconfig
        // with API_BASE_URL = https://... and reference it from project build settings.
        // Then replace the fallback below with Bundle.main.infoDictionary["API_BASE_URL"].
        let raw = Bundle.main.infoDictionary?["API_BASE_URL"] as? String
            ?? "https://jk.aican.cloud"
        guard let url = URL(string: raw) else {
            fatalError("Invalid API_BASE_URL: \(raw)")
        }
        return url
    }()
}
