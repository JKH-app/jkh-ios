import SwiftUI
import UIKit
import Combine

struct ChairmanMainView: View {
    @EnvironmentObject private var session: SessionViewModel
    @State private var selectedTab = 0

    init() {
        configureTabBarAppearance()
    }

    var body: some View {
        TabView(selection: $selectedTab) {
            ChairmanDashboardView()
                .tabItem {
                    Image(systemName: "square.grid.2x2.fill")
                    Text("Главная")
                }
                .tag(0)

            ChairmanEventsView()
                .tabItem {
                    Image(systemName: "calendar")
                    Text("События")
                }
                .tag(1)

            ChairmanVotesView()
                .tabItem {
                    Image(systemName: "checkmark.square.fill")
                    Text("Голосования")
                }
                .tag(2)

            ChairmanIssuesView()
                .tabItem {
                    Image(systemName: "exclamationmark.bubble.fill")
                    Text("Обращения")
                }
                .tag(3)

            ChairmanApplicationsView()
                .tabItem {
                    Image(systemName: "tray.full.fill")
                    Text("Заявки")
                }
                .tag(4)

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
