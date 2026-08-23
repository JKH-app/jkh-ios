import SwiftUI

struct ChairmanApplicationsView: View {
    var body: some View {
        NavigationView {
            VStack(spacing: 20) {
                Spacer()
                Image(systemName: "tray.and.arrow.down")
                    .font(.system(size: 56))
                    .foregroundColor(.secondary)
                Text("Управление заявками")
                    .font(.title3)
                    .fontWeight(.semibold)
                Text("Просмотр и обработка заявок жителей\nдоступны в веб-панели управления.")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal)
                Spacer()
            }
            .navigationTitle("Заявки")
            .navigationBarTitleDisplayMode(.large)
            .background(Color(.systemGroupedBackground))
        }
    }
}
