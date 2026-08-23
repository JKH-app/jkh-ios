import SwiftUI
import Combine

struct DashboardView: View {
    @EnvironmentObject private var session: SessionViewModel
    @StateObject private var eventsViewModel = EventsViewModel()
    @StateObject private var notificationsViewModel = NotificationsViewModel()
    @State private var appeared = false
    @State private var feedIndex: Int = 0

    private let feedTimer = Timer.publish(every: 4, on: .main, in: .common).autoconnect()

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView {
                    VStack(spacing: 20) {
                        headerView
                            .padding(.horizontal, 20)
                            .padding(.top, 12)

                        if let hero = latestAnnouncement {
                            heroCard(item: hero)
                                .padding(.horizontal, 20)
                        }

                        quickActionsSection
                            .padding(.horizontal, 20)

                        if !feedItems.isEmpty {
                            feedCarousel
                        }

                        Color.clear.frame(height: 24)
                    }
                    .opacity(appeared ? 1 : 0)
                    .offset(y: appeared ? 0 : 12)
                }
                .scrollIndicators(.hidden)
            }
            .navigationBarHidden(true)
        }
        .task {
            eventsViewModel.attach(session: session)
            notificationsViewModel.attach(session: session)
            await eventsViewModel.loadEvents()
            await notificationsViewModel.loadNotifications()
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                appeared = true
            }
        }
    }

    // MARK: - Feed carousel (auto-scrolling)

    private var feedItems: [EventItem] {
        let events = eventsViewModel.events.filter { $0.role == "event" }
        let notifs = notificationsViewModel.notifications.filter { $0.role == "notification" }
        return (events + notifs)
            .sorted { ($0.datetime ?? $0.created_at ?? 0) > ($1.datetime ?? $1.created_at ?? 0) }
            .prefix(6)
            .map { $0 }
    }

    private var feedCarousel: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                SectionTitle(title: "Лента")
                Spacer()
                NavigationLink {
                    NotificationsView()
                } label: {
                    HStack(spacing: 3) {
                        Text("Все")
                            .font(.system(size: 12, weight: .medium))
                        Image(systemName: "chevron.right")
                            .font(.system(size: 10, weight: .bold))
                    }
                    .foregroundColor(AppTheme.accent)
                }
            }
            .padding(.horizontal, 20)

            TabView(selection: $feedIndex) {
                ForEach(Array(feedItems.enumerated()), id: \.offset) { idx, item in
                    FeedCarouselCard(item: item)
                        .padding(.horizontal, 20)
                        .tag(idx)
                }
            }
            .tabViewStyle(.page(indexDisplayMode: .never))
            .frame(height: 156)
            .onReceive(feedTimer) { _ in
                guard feedItems.count > 1 else { return }
                withAnimation(.easeInOut(duration: 0.5)) {
                    feedIndex = (feedIndex + 1) % feedItems.count
                }
            }
            .onChange(of: feedItems.count) { _, newCount in
                if feedIndex >= newCount { feedIndex = 0 }
            }

            // Кастомные точки-индикаторы
            HStack(spacing: 5) {
                ForEach(0..<feedItems.count, id: \.self) { i in
                    Capsule()
                        .fill(i == feedIndex ? AppTheme.accent : AppTheme.cardBorder.opacity(0.6))
                        .frame(width: i == feedIndex ? 16 : 5, height: 5)
                        .animation(.easeInOut(duration: 0.3), value: feedIndex)
                }
            }
            .frame(maxWidth: .infinity)
            .padding(.top, 2)
        }
    }

    // MARK: - Header

    private var headerView: some View {
        HStack(alignment: .center, spacing: 12) {
            // Иконка ЖК
            ZStack {
                RoundedRectangle(cornerRadius: 10)
                    .fill(AppTheme.accent.opacity(0.12))
                    .frame(width: 40, height: 40)
                Image(systemName: "building.2.fill")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(AppTheme.accent)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text(session.user?.jk_info?.name ?? "Жилой комплекс")
                    .font(.system(size: 15, weight: .bold))
                    .foregroundColor(AppTheme.textPrimary)
                    .lineLimit(1)
                Text(session.user?.jk_info?.address ?? session.user?.name ?? "")
                    .font(.system(size: 12))
                    .foregroundColor(AppTheme.textSecondary)
                    .lineLimit(1)
            }

            Spacer()

            NavigationLink {
                ProfileView()
            } label: {
                InitialsAvatar(name: session.user?.name ?? "?", size: 40)
            }
        }
    }

    // MARK: - Hero card (оповещение/событие)

    private func heroCard(item: EventItem) -> some View {
        let isEvent = item.role == "event"
        let label = isEvent ? "Событие" : "Оповещение"
        let destination = isEvent ? AnyView(EventsListView()) : AnyView(NotificationsView())

        return NavigationLink { destination } label: {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    HStack(spacing: 5) {
                        Circle()
                            .fill(.white.opacity(0.85))
                            .frame(width: 5, height: 5)
                        Text(label.uppercased())
                            .font(.system(size: 10, weight: .bold))
                            .foregroundColor(.white.opacity(0.85))
                            .tracking(1)
                    }
                    .padding(.horizontal, 8)
                    .padding(.vertical, 4)
                    .background(Color.white.opacity(0.15))
                    .clipShape(Capsule())

                    Spacer()

                    Image(systemName: "arrow.up.right")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.7))
                }

                Text(item.title)
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)

                if let desc = item.description, !desc.isEmpty {
                    Text(desc)
                        .font(.system(size: 13))
                        .foregroundColor(.white.opacity(0.75))
                        .lineLimit(3)
                        .multilineTextAlignment(.leading)
                }

                HStack {
                    if let ts = item.datetime ?? item.created_at {
                        Text(formatDate(ts))
                            .font(.system(size: 11, weight: .medium))
                            .foregroundColor(.white.opacity(0.7))
                    }
                    Spacer()
                    Text("Подробнее →")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(.white.opacity(0.9))
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(18)
            .background(AppTheme.heroGradient)
            .cornerRadius(AppTheme.radiusL)
            .shadow(color: AppTheme.accent.opacity(0.2), radius: 12, x: 0, y: 4)
        }
        .buttonStyle(.plain)
    }

    // MARK: - Quick actions

    private var quickActionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            SectionTitle(title: "Разделы")

            LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
                NavigationLink {
                    IssuesView()
                } label: {
                    QuickActionCard(icon: "exclamationmark.bubble.fill", title: "Обращения", subtitle: "Жалобы и заявки")
                }
                .buttonStyle(.plain)

                NavigationLink {
                    VotesView()
                } label: {
                    QuickActionCard(icon: "checkmark.square.fill", title: "Голосования", subtitle: "Решения жильцов")
                }
                .buttonStyle(.plain)

                NavigationLink {
                    EventsListView()
                } label: {
                    QuickActionCard(icon: "calendar", title: "События", subtitle: "Расписание")
                }
                .buttonStyle(.plain)

                NavigationLink {
                    WorkersView()
                } label: {
                    QuickActionCard(icon: "wrench.and.screwdriver.fill", title: "Мастера", subtitle: "Вызов специалиста")
                }
                .buttonStyle(.plain)

                NavigationLink {
                    HouseView()
                } label: {
                    QuickActionCard(icon: "house.fill", title: "О доме", subtitle: "Информация о ЖК")
                }
                .buttonStyle(.plain)

                NavigationLink {
                    ReportsView()
                } label: {
                    QuickActionCard(icon: "doc.text.fill", title: "Отчёты", subtitle: "Финансы, смета")
                }
                .buttonStyle(.plain)
            }
        }
    }

    // MARK: - Data

    private var latestAnnouncement: EventItem? {
        // Сначала последнее уведомление/оповещение, иначе — ближайшее событие
        let notif = notificationsViewModel.notifications
            .sorted { ($0.created_at ?? 0) > ($1.created_at ?? 0) }
            .first
        if let n = notif { return n }
        let now = Int(Date().timeIntervalSince1970)
        return eventsViewModel.events
            .filter { ($0.datetime ?? 0) > now }
            .sorted { ($0.datetime ?? 0) < ($1.datetime ?? 0) }
            .first
    }

    private func formatDate(_ timestamp: Int) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp))
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "d MMM, HH:mm"
        return formatter.string(from: date)
    }
}

// MARK: - Quick action card

struct QuickActionCard: View {
    let icon: String
    let title: String
    let subtitle: String

    var body: some View {
        AppCard(padding: 14) {
            VStack(alignment: .leading, spacing: 14) {
                AccentIconBubble(systemName: icon, size: 40, iconSize: 16)

                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(AppTheme.textPrimary)
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(AppTheme.textSecondary)
                        .lineLimit(1)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
            .frame(minHeight: 90)
        }
    }
}

// MARK: - Feed carousel card (event or notification)

struct FeedCarouselCard: View {
    let item: EventItem

    private var isEvent: Bool { item.role == "event" }

    var body: some View {
        NavigationLink {
            NotificationsView()
        } label: {
            HStack(alignment: .top, spacing: 12) {
                AccentIconBubble(
                    systemName: isEvent ? "calendar" : "bell.fill",
                    size: 42,
                    iconSize: 16,
                    color: isEvent ? AppTheme.accent : AppTheme.warning
                )

                VStack(alignment: .leading, spacing: 6) {
                    HStack(spacing: 6) {
                        Text(isEvent ? "СОБЫТИЕ" : "УВЕДОМЛЕНИЕ")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(isEvent ? AppTheme.accent : AppTheme.warning)
                            .tracking(0.8)
                        if let ts = item.datetime ?? item.created_at {
                            Text("·")
                                .font(.system(size: 9, weight: .bold))
                                .foregroundColor(AppTheme.textTertiary)
                            Text(formatDate(ts))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(AppTheme.textSecondary)
                        }
                        Spacer()
                    }

                    Text(item.title)
                        .font(.system(size: 14, weight: .semibold))
                        .foregroundColor(AppTheme.textPrimary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    if let desc = item.description, !desc.isEmpty {
                        Text(desc)
                            .font(.system(size: 12))
                            .foregroundColor(AppTheme.textSecondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }

                    Spacer(minLength: 0)

                    if let author = item.author {
                        HStack(spacing: 5) {
                            InitialsAvatar(name: author.name, size: 18)
                            Text(author.name)
                                .font(.system(size: 11))
                                .foregroundColor(AppTheme.textSecondary)
                                .lineLimit(1)
                        }
                    }
                }
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .topLeading)
            .frame(height: 130)
            .background(AppTheme.card)
            .cornerRadius(AppTheme.radiusM)
            .overlay(
                RoundedRectangle(cornerRadius: AppTheme.radiusM)
                    .stroke(AppTheme.cardBorder.opacity(0.5), lineWidth: 0.5)
            )
            .shadow(color: AppTheme.shadow(0.05), radius: 6, x: 0, y: 2)
        }
        .buttonStyle(.plain)
    }

    private func formatDate(_ timestamp: Int) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp))
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.dateFormat = "d MMM, HH:mm"
        return formatter.string(from: date)
    }
}

#Preview {
    DashboardView()
        .environmentObject(SessionViewModel())
}
