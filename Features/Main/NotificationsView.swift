import SwiftUI

enum FeedFilter: Hashable {
    case all, events, reports
}

struct NotificationsView: View {
    @StateObject private var notificationsViewModel = NotificationsViewModel()
    @StateObject private var eventsViewModel = EventsViewModel()
    @EnvironmentObject private var session: SessionViewModel
    @State private var filter: FeedFilter = .all
    @State private var appeared = false

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                VStack(spacing: 0) {
                    HStack {
                        VStack(alignment: .leading, spacing: 3) {
                            Text("Лента")
                                .font(.system(size: 22, weight: .bold))
                                .foregroundColor(AppTheme.textPrimary)
                            Text("События и уведомления")
                                .font(.system(size: 12))
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        Spacer()
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 14)

                    SegmentedTabs(
                        selection: $filter,
                        tabs: [
                            SegmentedTab(value: .all,     label: "Все",      count: allItems.count),
                            SegmentedTab(value: .events,  label: "События",  count: eventsViewModel.events.filter { $0.role == "event" }.count),
                            SegmentedTab(value: .reports, label: "Отчёты",   count: notificationsViewModel.notifications.filter { $0.role == "notification" }.count)
                        ]
                    )
                    .padding(.horizontal, 20)
                    .padding(.bottom, 14)

                    content
                }
            }
            .navigationBarHidden(true)
            .task {
                notificationsViewModel.attach(session: session)
                eventsViewModel.attach(session: session)
                await notificationsViewModel.loadNotifications()
                await eventsViewModel.loadEvents()
                withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                    appeared = true
                }
            }
        }
    }

    // MARK: - Data

    var allItems: [EventItem] {
        let evs = eventsViewModel.events
            .filter { $0.role == "event" }
            .sorted { ($0.datetime ?? 0) > ($1.datetime ?? 0) }
        let nots = notificationsViewModel.notifications
            .filter { $0.role == "notification" }
            .sorted { ($0.created_at ?? 0) > ($1.created_at ?? 0) }
        return evs + nots
    }

    var filteredItems: [EventItem] {
        switch filter {
        case .all:     return allItems
        case .events:  return eventsViewModel.events.filter { $0.role == "event" }.sorted { ($0.datetime ?? 0) > ($1.datetime ?? 0) }
        case .reports: return notificationsViewModel.notifications.filter { $0.role == "notification" }.sorted { ($0.created_at ?? 0) > ($1.created_at ?? 0) }
        }
    }

    var isLoading: Bool {
        notificationsViewModel.isLoading || eventsViewModel.isLoading
    }

    var errorMessage: String? {
        notificationsViewModel.errorMessage ?? eventsViewModel.errorMessage
    }

    @ViewBuilder
    private var content: some View {
        if isLoading && filteredItems.isEmpty {
            ScrollView { SkeletonList(count: 5) }
        } else if let errorMessage = errorMessage, filteredItems.isEmpty {
            VStack(spacing: 14) {
                ZStack {
                    Circle().fill(AppTheme.danger.opacity(0.10))
                        .frame(width: 88, height: 88)
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 30))
                        .foregroundColor(AppTheme.danger)
                }
                Text(errorMessage)
                    .font(.system(size: 13))
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                AppButton(title: "Повторить", style: .secondary) {
                    Task {
                        await notificationsViewModel.refresh()
                        await eventsViewModel.refresh()
                    }
                }
                .frame(maxWidth: 180)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if filteredItems.isEmpty {
            EmptyStateView(
                icon: filter == .events ? "calendar" : (filter == .reports ? "bell.slash" : "tray"),
                title: emptyTitle,
                subtitle: nil
            )
        } else {
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(Array(filteredItems.enumerated()), id: \.element.id) { index, item in
                        Group {
                            if item.role == "event" {
                                EventRowView(event: item)
                            } else {
                                NotificationRowView(notification: item)
                            }
                        }
                        .opacity(appeared ? 1 : 0)
                        .offset(y: appeared ? 0 : 12)
                        .animation(
                            .spring(response: 0.35, dampingFraction: 0.85).delay(Double(index) * 0.03),
                            value: appeared
                        )
                    }
                }
                .padding(.horizontal, 20)
                .padding(.bottom, 20)
            }
            .scrollIndicators(.hidden)
            .refreshable {
                await notificationsViewModel.refresh()
                await eventsViewModel.refresh()
            }
        }
    }

    private var emptyTitle: String {
        switch filter {
        case .all:     return "Лента пуста"
        case .events:  return "Нет событий"
        case .reports: return "Нет уведомлений"
        }
    }
}

// MARK: - Notification row

struct NotificationRowView: View {
    let notification: EventItem

    var body: some View {
        AppCard(padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 12) {
                    AccentIconBubble(systemName: "bell.fill", size: 38, iconSize: 14, color: AppTheme.warning)

                    VStack(alignment: .leading, spacing: 5) {
                        Text(notification.title)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(AppTheme.textPrimary)
                            .multilineTextAlignment(.leading)

                        if let desc = notification.description, !desc.isEmpty {
                            Text(desc)
                                .font(.system(size: 12))
                                .foregroundColor(AppTheme.textSecondary)
                                .multilineTextAlignment(.leading)
                                .lineLimit(3)
                        }
                    }
                    Spacer(minLength: 0)
                }

                Divider().background(AppTheme.divider).padding(.top, 2)

                HStack(spacing: 8) {
                    if let author = notification.author {
                        HStack(spacing: 6) {
                            InitialsAvatar(name: author.name, size: 20)
                            Text(author.name)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(AppTheme.textSecondary)
                                .lineLimit(1)
                        }
                    }
                    Spacer()
                    Text(formatDate(notification.created_at))
                        .font(.system(size: 11))
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
        }
    }

    private func formatDate(_ timestamp: Int?) -> String {
        guard let timestamp = timestamp else { return "" }
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp))
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: date)
    }
}

#Preview {
    NotificationsView()
        .environmentObject(SessionViewModel())
}
