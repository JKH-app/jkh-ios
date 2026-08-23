import SwiftUI

struct ChairmanEventsView: View {
    @EnvironmentObject private var session: SessionViewModel
    @StateObject private var viewModel = ChairmanEventsViewModel()
    @State private var showCreateSheet = false
    @State private var filterType: String? = nil

    private let accent = Color(red: 0.18, green: 0.35, blue: 0.85)

    var filteredEvents: [EventItem] {
        guard let filter = filterType else { return viewModel.events }
        return viewModel.events.filter { $0.role == filter }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                // Фильтр
                HStack(spacing: 8) {
                    FilterChip(label: "Все", isSelected: filterType == nil) { filterType = nil }
                    FilterChip(label: "События", isSelected: filterType == "event") { filterType = "event" }
                    FilterChip(label: "Уведомления", isSelected: filterType == "notification") { filterType = "notification" }
                }
                .padding(.horizontal)
                .padding(.vertical, 12)
                .background(Color(.systemGroupedBackground))

                if viewModel.isLoading {
                    Spacer()
                    ProgressView()
                    Spacer()
                } else if filteredEvents.isEmpty {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "calendar.badge.exclamationmark")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("Нет записей")
                            .foregroundColor(.secondary)
                    }
                    Spacer()
                } else {
                    List {
                        ForEach(filteredEvents) { event in
                            ChairmanEventRowView(event: event)
                                .swipeActions(edge: .trailing, allowsFullSwipe: true) {
                                    Button(role: .destructive) {
                                        Task { await viewModel.deleteEvent(session: session, id: event.id) }
                                    } label: {
                                        Label("Удалить", systemImage: "trash")
                                    }
                                }
                        }
                    }
                    .listStyle(.insetGrouped)
                    .refreshable {
                        await viewModel.load(session: session)
                    }
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("События и уведомления")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        showCreateSheet = true
                    } label: {
                        Image(systemName: "plus")
                            .foregroundColor(accent)
                    }
                }
            }
            .sheet(isPresented: $showCreateSheet) {
                CreateEventSheet(viewModel: viewModel)
                    .environmentObject(session)
            }
        }
        .task {
            await viewModel.load(session: session)
        }
    }
}

private struct ChairmanEventRowView: View {
    let event: EventItem

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Image(systemName: event.role == "event" ? "calendar" : "bell.fill")
                    .foregroundColor(event.role == "event" ? .green : .purple)
                    .font(.caption2)
                Text(event.role_label ?? (event.role == "event" ? "Событие" : "Уведомление"))
                    .font(.caption)
                    .foregroundColor(event.role == "event" ? .green : .purple)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background((event.role == "event" ? Color.green : Color.purple).opacity(0.1))
                    .cornerRadius(8)
                Spacer()
                if let dt = event.datetime_formatted {
                    Text(dt)
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
            }
            Text(event.title)
                .font(.subheadline)
                .fontWeight(.semibold)
            if let desc = event.description, !desc.isEmpty {
                Text(desc)
                    .font(.caption)
                    .foregroundColor(.secondary)
                    .lineLimit(2)
            }
        }
        .padding(.vertical, 4)
    }
}

private struct FilterChip: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void

    private let accent = Color(red: 0.18, green: 0.35, blue: 0.85)

    var body: some View {
        Button(action: action) {
            Text(label)
                .font(.subheadline)
                .fontWeight(isSelected ? .semibold : .regular)
                .padding(.horizontal, 14)
                .padding(.vertical, 7)
                .background(isSelected ? accent : Color(.secondarySystemFill))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(20)
        }
    }
}

private struct CreateEventSheet: View {
    @ObservedObject var viewModel: ChairmanEventsViewModel
    @EnvironmentObject var session: SessionViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var role = "notification"
    @State private var title = ""
    @State private var description = ""
    @State private var selectedDate = Date()
    @State private var isLoading = false

    private let accent = Color(red: 0.18, green: 0.35, blue: 0.85)

    var body: some View {
        NavigationView {
            Form {
                Section("Тип") {
                    Picker("Тип", selection: $role) {
                        Text("Уведомление").tag("notification")
                        Text("Событие").tag("event")
                    }
                    .pickerStyle(.segmented)
                }

                Section("Содержание") {
                    TextField("Заголовок", text: $title)
                    TextField("Описание", text: $description, axis: .vertical)
                        .lineLimit(3...6)
                }

                if role == "event" {
                    Section("Дата и время") {
                        DatePicker("Дата", selection: $selectedDate, displayedComponents: [.date, .hourAndMinute])
                    }
                }
            }
            .navigationTitle("Новая запись")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Создать") {
                        guard !title.trimmingCharacters(in: .whitespaces).isEmpty else { return }
                        isLoading = true
                        Task {
                            let dt = role == "event" ? Int(selectedDate.timeIntervalSince1970) : nil
                            let success = await viewModel.createEvent(
                                session: session,
                                role: role,
                                title: title,
                                description: description,
                                datetime: dt
                            )
                            isLoading = false
                            if success { dismiss() }
                        }
                    }
                    .disabled(title.trimmingCharacters(in: .whitespaces).isEmpty || isLoading)
                    .fontWeight(.semibold)
                    .foregroundColor(accent)
                }
            }
        }
    }
}
