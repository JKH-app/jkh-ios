import SwiftUI

struct WorkerMainView: View {
    @EnvironmentObject private var session: SessionViewModel
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            WorkerRequestsView()
                .tabItem {
                    Label("Заявки", systemImage: "tray.full.fill")
                }
                .tag(0)

            WorkerProfileView()
                .tabItem {
                    Label("Профиль", systemImage: "person.crop.circle.fill")
                }
                .tag(1)
        }
        .accentColor(WorkersTheme.accent)
    }
}

#Preview {
    WorkerMainView()
        .environmentObject(SessionViewModel())
}
