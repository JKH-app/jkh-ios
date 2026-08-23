import SwiftUI

enum EventFilter: Hashable {
    case all, today, week, past
}

struct EventsListView: View {
    @StateObject private var viewModel = EventsViewModel()
    @EnvironmentObject private var session: SessionViewModel
    @State private var appeared = false
    @State private var filter: EventFilter = .all

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("События")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(AppTheme.textPrimary)
                        Text("\(viewModel.events.count) всего")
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
                        SegmentedTab(value: .all,   label: "Все",       count: viewModel.events.count),
                        SegmentedTab(value: .today, label: "Сегодня",   count: count(for: .today)),
                        SegmentedTab(value: .week,  label: "Неделя",    count: count(for: .week)),
                        SegmentedTab(value: .past,  label: "Прошедшие", count: count(for: .past))
                    ]
                )
                .padding(.horizontal, 20)
                .padding(.bottom, 14)

                content
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task {
            viewModel.attach(session: session)
            await viewModel.loadEvents()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                appeared = true
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.events.isEmpty {
            ScrollView { SkeletonList(count: 5) }
        } else if let errorMessage = viewModel.errorMessage {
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
                    Task { await viewModel.refresh() }
                }
                .frame(maxWidth: 180)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if filtered.isEmpty {
            EmptyStateView(
                icon: "calendar",
                title: emptyTitle,
                subtitle: emptySubtitle
            )
        } else {
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(Array(filtered.enumerated()), id: \.element.id) { index, event in
                        EventRowView(event: event)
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
                await viewModel.refresh()
            }
        }
    }

    // MARK: - Filtering

    private func count(for f: EventFilter) -> Int {
        filtered(for: f).count
    }

    private var filtered: [EventItem] {
        filtered(for: filter)
    }

    private func filtered(for f: EventFilter) -> [EventItem] {
        let now = Date()
        let cal = Calendar.current
        let startOfToday = cal.startOfDay(for: now)
        let endOfToday = cal.date(byAdding: .day, value: 1, to: startOfToday) ?? now
        let weekEnd = cal.date(byAdding: .day, value: 7, to: startOfToday) ?? now

        return viewModel.events.filter { event in
            guard let ts = event.datetime else {
                return f == .all
            }
            let date = Date(timeIntervalSince1970: TimeInterval(ts))
            switch f {
            case .all:   return true
            case .today: return date >= startOfToday && date < endOfToday
            case .week:  return date >= startOfToday && date < weekEnd
            case .past:  return date < startOfToday
            }
        }
    }

    private var emptyTitle: String {
        switch filter {
        case .all:   return "Нет событий"
        case .today: return "На сегодня пусто"
        case .week:  return "На неделю пусто"
        case .past:  return "Архив пуст"
        }
    }

    private var emptySubtitle: String? {
        switch filter {
        case .all:   return "Здесь появятся предстоящие события"
        case .today: return nil
        case .week:  return nil
        case .past:  return nil
        }
    }
}

struct EventRowView: View {
    let event: EventItem

    var body: some View {
        AppCard(padding: 14) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(alignment: .top, spacing: 12) {
                    if let datetime = event.datetime {
                        dateBlock(datetime)
                    }

                    VStack(alignment: .leading, spacing: 5) {
                        Text(event.title)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(AppTheme.textPrimary)
                            .multilineTextAlignment(.leading)
                            .lineLimit(2)

                        if let desc = event.description, !desc.isEmpty {
                            Text(desc)
                                .font(.system(size: 12))
                                .foregroundColor(AppTheme.textSecondary)
                                .multilineTextAlignment(.leading)
                                .lineLimit(2)
                        }
                    }
                    Spacer(minLength: 0)
                }

                Divider().background(AppTheme.divider).padding(.top, 2)

                HStack(spacing: 8) {
                    if let author = event.author {
                        HStack(spacing: 6) {
                            InitialsAvatar(name: author.name, size: 20)
                            Text(author.name)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(AppTheme.textSecondary)
                                .lineLimit(1)
                        }
                    }
                    Spacer()
                    if let datetime = event.datetime {
                        HStack(spacing: 4) {
                            Image(systemName: "clock")
                                .font(.system(size: 9))
                            Text(formatTime(datetime))
                                .font(.system(size: 11, weight: .medium))
                        }
                        .foregroundColor(AppTheme.textSecondary)
                    } else if let created_at = event.created_at {
                        Text(formatDate(created_at))
                            .font(.system(size: 11))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
            }
        }
    }

    private func dateBlock(_ timestamp: Int) -> some View {
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp))
        let cal = Calendar.current
        let day = cal.component(.day, from: date)
        let monthFormatter = DateFormatter()
        monthFormatter.locale = Locale(identifier: "ru_RU")
        monthFormatter.dateFormat = "MMM"
        let month = monthFormatter.string(from: date).uppercased()

        return VStack(spacing: 1) {
            Text(month)
                .font(.system(size: 10, weight: .bold))
                .foregroundColor(AppTheme.accent.opacity(0.8))
                .tracking(0.5)
            Text("\(day)")
                .font(.system(size: 18, weight: .bold))
                .foregroundColor(AppTheme.accent)
        }
        .frame(width: 44, height: 44)
        .background(AppTheme.accent.opacity(0.08))
        .cornerRadius(AppTheme.radiusS)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.radiusS)
                .stroke(AppTheme.accent.opacity(0.15), lineWidth: 0.5)
        )
    }

    private func formatTime(_ timestamp: Int) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp))
        let formatter = DateFormatter()
        formatter.dateFormat = "HH:mm"
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: date)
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
    NavigationStack {
        EventsListView()
            .environmentObject(SessionViewModel())
    }
}
