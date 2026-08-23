import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var session: SessionViewModel

    var body: some View {
        Group {
            if session.isAuthenticated {
                switch UserRole(rawValue: session.user?.role ?? "") {
                case .admin:
                    AdminMainView()
                case .chairman:
                    ChairmanMainView()
                case .worker:
                    WorkerMainView()
                default:
                    MainView()
                }
            } else {
                LoginView()
            }
        }
        .preferredColorScheme(.light)
    }
}

#Preview {
    ContentView()
        .environmentObject(SessionViewModel())
}
