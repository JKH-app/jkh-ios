import SwiftUI

struct MapView: View {
    var body: some View {
        NavigationStack {
            VStack {
                Text("Карта")
                    .font(.title)
                    .bold()
                
                Text("Здесь будет карта")
                    .foregroundColor(.secondary)
                    .padding()
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(Color(UIColor.systemGroupedBackground))
            .navigationTitle("Карта")
        }
    }
}

#Preview {
    MapView()
}

