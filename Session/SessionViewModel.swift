import Foundation
import Combine

@MainActor
final class SessionViewModel: ObservableObject {
    @Published private(set) var isAuthenticated: Bool
    @Published private(set) var user: User?
    @Published private(set) var accessToken: String?
    @Published private(set) var refreshToken: String?

    private static let accessTokenKey = "accessToken"
    private static let refreshTokenKey = "refreshToken"
    private static let userDefaultsUserKey = "user"

    private let apiClient: APIClient

    init(apiClient: APIClient = .shared) {
        self.apiClient = apiClient
        let storedAccessToken = KeychainHelper.load(forKey: Self.accessTokenKey)
        let storedRefreshToken = KeychainHelper.load(forKey: Self.refreshTokenKey)

        self.accessToken = storedAccessToken
        self.refreshToken = storedRefreshToken
        self.isAuthenticated = storedAccessToken != nil

        if let userData = UserDefaults.standard.data(forKey: Self.userDefaultsUserKey),
           let decodedUser = try? JSONDecoder().decode(User.self, from: userData) {
            self.user = decodedUser
        }
    }

    func signIn(user: User, accessToken: String, refreshToken: String) {
        self.user = user
        self.accessToken = accessToken
        self.refreshToken = refreshToken
        isAuthenticated = true

        try? KeychainHelper.save(accessToken, forKey: Self.accessTokenKey)
        try? KeychainHelper.save(refreshToken, forKey: Self.refreshTokenKey)

        if let userData = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(userData, forKey: Self.userDefaultsUserKey)
        }
    }

    func updateTokens(accessToken: String, refreshToken: String) {
        self.accessToken = accessToken
        self.refreshToken = refreshToken

        try? KeychainHelper.save(accessToken, forKey: Self.accessTokenKey)
        try? KeychainHelper.save(refreshToken, forKey: Self.refreshTokenKey)
    }

    func updateUser(_ user: User) {
        self.user = user
        if let userData = try? JSONEncoder().encode(user) {
            UserDefaults.standard.set(userData, forKey: Self.userDefaultsUserKey)
        }
    }

    func refreshAccessToken() async -> Bool {
        guard let refreshToken = refreshToken else { return false }

        do {
            let response = try await apiClient.refreshToken(refreshToken: refreshToken)
            if response.success,
               let newAccessToken = response.access_token,
               let newRefreshToken = response.refresh_token {
                updateTokens(accessToken: newAccessToken, refreshToken: newRefreshToken)
                return true
            }
        } catch {
            await signOut()
        }

        return false
    }

    #if DEBUG
    func signInDemo() {
        DemoMode.shared.isActive = true
        signIn(
            user: DemoMode.mockUser,
            accessToken: "demo-access-token",
            refreshToken: "demo-refresh-token"
        )
    }
    #endif

    func signOut() async {
        DemoMode.shared.isActive = false
        if let token = accessToken {
            _ = try? await apiClient.logout(accessToken: token)
        }

        user = nil
        accessToken = nil
        refreshToken = nil
        isAuthenticated = false

        KeychainHelper.delete(forKey: Self.accessTokenKey)
        KeychainHelper.delete(forKey: Self.refreshTokenKey)
        UserDefaults.standard.removeObject(forKey: Self.userDefaultsUserKey)
    }
}
