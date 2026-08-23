import SwiftUI

struct IssuesView: View {
    @EnvironmentObject private var session: SessionViewModel
    @StateObject private var viewModel = IssuesViewModel()
    @State private var showCreate = false
    @State private var appeared = false

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                header
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 12)

                categoryFilters
                    .padding(.bottom, 10)

                content
            }
        }
        .navigationBarHidden(true)
        .toast($viewModel.toast)
        .onAppear { viewModel.attach(session: session) }
        .task {
            await viewModel.loadIssues()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                appeared = true
            }
        }
        .sheet(isPresented: $showCreate) {
            CreateIssueView { title, desc, cat, prio, addr, photos, videos in
                await viewModel.createIssue(
                    title: title,
                    description: desc,
                    category: cat,
                    priority: prio,
                    address: addr,
                    photos: photos,
                    videos: videos
                )
            }
        }
    }

    private var header: some View {
        HStack {
            VStack(alignment: .leading, spacing: 3) {
                Text("Мои заявки")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(AppTheme.textPrimary)
                Text("\(viewModel.filtered.count) активных")
                    .font(.system(size: 12))
                    .foregroundColor(AppTheme.textSecondary)
            }
            Spacer()
            Button {
                Haptics.light()
                showCreate = true
            } label: {
                Image(systemName: "plus")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 36, height: 36)
                    .background(AppTheme.accent)
                    .clipShape(Circle())
                    .shadow(color: AppTheme.shadow(0.2), radius: 6, x: 0, y: 3)
            }
        }
    }

    private var categoryFilters: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                IssueCategoryChip(
                    title: "Все",
                    isSelected: viewModel.selectedCategory == nil
                ) {
                    Haptics.light()
                    withAnimation(.easeInOut(duration: 0.2)) {
                        viewModel.selectedCategory = nil
                    }
                }
                ForEach(IssueCategory.allCases, id: \.self) { cat in
                    IssueCategoryChip(
                        title: cat.label,
                        isSelected: viewModel.selectedCategory == cat
                    ) {
                        Haptics.light()
                        withAnimation(.easeInOut(duration: 0.2)) {
                            viewModel.selectedCategory = cat
                        }
                    }
                }
            }
            .padding(.horizontal, 20)
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.issues.isEmpty {
            ScrollView { SkeletonList(count: 4) }
        } else if viewModel.filtered.isEmpty {
            EmptyStateView(
                icon: "exclamationmark.bubble",
                title: "Заявок пока нет",
                subtitle: "Нажмите + чтобы создать первую заявку"
            )
        } else {
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(Array(viewModel.filtered.enumerated()), id: \.element.id) { index, issue in
                        IssueCard(issue: issue)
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
            .refreshable { await viewModel.loadIssues() }
        }
    }
}

// MARK: - Components

private struct IssueCategoryChip: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: .medium))
            .foregroundColor(isSelected ? .white : AppTheme.textSecondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(isSelected ? AppTheme.accent : AppTheme.card)
            )
        }
    }
}

private struct IssueCard: View {
    let issue: IssueItem

    var body: some View {
        AppCard(padding: 0) {
            VStack(spacing: 0) {
                // Верхняя цветная полоска
                Rectangle()
                    .fill(issue.isEmergency ? Color.red : AppTheme.accent)
                    .frame(height: 3)

                VStack(alignment: .leading, spacing: 10) {
                    if issue.isEmergency {
                        Text("ЭКСТРЕННО")
                            .font(.system(size: 10, weight: .bold))
                            .tracking(0.5)
                            .foregroundColor(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(Color.red)
                            .clipShape(Capsule())
                    }

                    Text(issue.title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(AppTheme.textPrimary)
                        .lineLimit(2)
                        .multilineTextAlignment(.leading)

                    if let desc = issue.description, !desc.isEmpty {
                        Text(desc)
                            .font(.system(size: 13))
                            .foregroundColor(AppTheme.textSecondary)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                    }

                    if !issue.photos.isEmpty {
                        ScrollView(.horizontal, showsIndicators: false) {
                            HStack(spacing: 6) {
                                ForEach(issue.photos, id: \.self) { path in
                                    let url = URL(string: APIClient.baseURL.absoluteString + path)
                                    AsyncImage(url: url) { phase in
                                        switch phase {
                                        case .success(let img):
                                            img.resizable().scaledToFill()
                                        default:
                                            Color.gray.opacity(0.2)
                                        }
                                    }
                                    .frame(width: 40, height: 40)
                                    .clipShape(RoundedRectangle(cornerRadius: 6))
                                }
                            }
                        }
                    }

                    HStack(spacing: 8) {
                        Text(issue.categoryLabel)
                            .font(.system(size: 11))
                            .foregroundColor(AppTheme.textSecondary)

                        StatusBadge(status: issue.status, label: issue.statusLabel)

                        Spacer()

                        Text(formatDate(issue.createdAt))
                            .font(.system(size: 11))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                }
                .padding(14)
            }
        }
    }

    private func formatDate(_ ts: Int) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(ts))
        let f = DateFormatter()
        f.locale = Locale(identifier: "ru_RU")
        f.dateFormat = "d MMM, HH:mm"
        return f.string(from: date)
    }
}
