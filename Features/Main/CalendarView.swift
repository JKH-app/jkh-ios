import SwiftUI

struct CalendarView: View {
    var body: some View {
        EventsListView()
    }
}

#Preview {
    CalendarView()
        .environmentObject(SessionViewModel())
}

