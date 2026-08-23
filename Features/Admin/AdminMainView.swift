import SwiftUI
import UIKit

struct AdminMainView: View {
    @EnvironmentObject private var session: SessionViewModel
    @State private var selectedTab = 0

    init() {
        configureTabBarAppearance()
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            AdminDashboardView()
                .tabItem {
                    Image(systemName: "chart.bar.fill")
                    Text("Панель")
                }
                .tag(0)

            AdminUsersView()
                .tabItem {
                    Image(systemName: "person.3.fill")
                    Text("Пользователи")
                }
                .tag(1)

            AdminJkView()
                .tabItem {
                    Image(systemName: "building.2.fill")
                    Text("ЖК")
                }
                .tag(2)

            AdminEventsView()
                .tabItem {
                    Image(systemName: "calendar")
                    Text("События")
                }
                .tag(3)

            AdminVotesView()
                .tabItem {
                    Image(systemName: "checkmark.square.fill")
                    Text("Голосования")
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
