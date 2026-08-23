import SwiftUI
import UIKit

struct MainView: View {
    @EnvironmentObject private var session: SessionViewModel
    @StateObject private var workersViewModel = WorkersViewModel()
    @State private var selectedTab = 0

    init() {
        configureTabBarAppearance()
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            DashboardView()
                .environmentObject(workersViewModel)
                .tabItem {
                    Image(systemName: "house.fill")
                    Text("Главная")
                }
                .tag(0)

            IssuesView()
                .tabItem {
                    Image(systemName: "exclamationmark.bubble.fill")
                    Text("Заявки")
                }
                .tag(1)

            NotificationsView()
                .tabItem {
                    Image(systemName: "bell.fill")
                    Text("Лента")
                }
                .tag(2)

            ChatView()
                .tabItem {
                    Image(systemName: "message.fill")
                    Text("Чат")
                }
                .tag(3)

            ProfileView()
                .tabItem {
                    Image(systemName: "person.crop.circle.fill")
                    Text("Профиль")
                }
                .tag(4)
        }
        .tint(AppTheme.accent)
    }

    private func configureTabBarAppearance() {
        let appearance = UITabBarAppearance()
        appearance.configureWithOpaqueBackground()
        appearance.backgroundColor = UIColor(AppTheme.bg)
        appearance.shadowColor = UIColor(AppTheme.cardBorder.opacity(0.5))

        let normal = UITabBarItemAppearance()
        normal.normal.iconColor = UIColor(AppTheme.textSecondary)
        normal.normal.titleTextAttributes = [.foregroundColor: UIColor(AppTheme.textSecondary)]
        normal.selected.iconColor = UIColor(AppTheme.accent)
        normal.selected.titleTextAttributes = [.foregroundColor: UIColor(AppTheme.accent)]
        appearance.stackedLayoutAppearance = normal
        appearance.inlineLayoutAppearance = normal
        appearance.compactInlineLayoutAppearance = normal

        UITabBar.appearance().standardAppearance = appearance
        if #available(iOS 15.0, *) {
            UITabBar.appearance().scrollEdgeAppearance = appearance
        }
    }
}

#Preview {
    MainView()
        .environmentObject(SessionViewModel())
}
