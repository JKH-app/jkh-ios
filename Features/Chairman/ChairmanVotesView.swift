import SwiftUI
import Combine

// MARK: - ViewModel

@MainActor
final class ChairmanVotesViewModel: ObservableObject {
    @Published var votes: [VoteItem] = []
    @Published var isLoading = false
    @Published var errorMessage: String?
    @Published var actionMessage: String?

    private let api = APIClient.shared

    func load(session: SessionViewModel) async {
        guard let token = session.accessToken else { return }
        isLoading = true
        errorMessage = nil
        do {
            let resp = try await api.getVotes(accessToken: token)
            votes = resp.data ?? []
        } catch {
            if isUnauthorized(error) {
                if await session.refreshAccessToken() { await load(session: session); return }
            }
            errorMessage = error.localizedDescription
        }
        isLoading = false
    }

    func create(session: SessionViewModel, title: String, description: String,
                isAnonymous: Bool, options: [String], endsAt: Int?) async -> Bool {
        guard let token = session.accessToken else { return false }
        let req = CreateVoteRequest(jk_id: nil, title: title, description: description,
                                    is_anonymous: isAnonymous, options: options, ends_at: endsAt)
        do {
            let resp = try await api.createVote(accessToken: token, request: req)
            if resp.success {
                await load(session: session)
                actionMessage = "Голосование создано"
                return true
            } else {
                actionMessage = resp.message ?? "Ошибка"
            }
        } catch {
            actionMessage = error.localizedDescription
        }
        return false
    }

    func close(session: SessionViewModel, id: String) async {
        guard let token = session.accessToken else { return }
        do {
            let resp = try await api.closeVote(accessToken: token, id: id)
            if resp.success {
                await load(session: session)
                actionMessage = "Голосование завершено"
            } else {
                actionMessage = resp.message ?? "Ошибка"
            }
        } catch {
            actionMessage = error.localizedDescription
        }
    }

    func delete(session: SessionViewModel, id: String) async {
        guard let token = session.accessToken else { return }
        do {
            let resp = try await api.deleteVote(accessToken: token, id: id)
            if resp.success {
                votes.removeAll { $0.id == id }
                actionMessage = "Голосование удалено"
            } else {
                actionMessage = resp.message ?? "Ошибка"
            }
        } catch {
            actionMessage = error.localizedDescription
        }
    }
}

// MARK: - Main View

struct ChairmanVotesView: View {
    @EnvironmentObject private var session: SessionViewModel
    @StateObject private var viewModel = ChairmanVotesViewModel()
    @State private var showCreate = false
    @State private var selectedVote: VoteItem? = nil
    @State private var filterStatus: String? = nil

    private let accent = Color(red: 0.18, green: 0.35, blue: 0.85)

    var filtered: [VoteItem] {
        guard let f = filterStatus else { return viewModel.votes }
        return viewModel.votes.filter { $0.status == f }
    }

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                HStack(spacing: 8) {
                    ChairmanVoteFilterChip(label: "Все", isSelected: filterStatus == nil) { filterStatus = nil }
                    ChairmanVoteFilterChip(label: "Активные", isSelected: filterStatus == "active") { filterStatus = "active" }
                    ChairmanVoteFilterChip(label: "Завершённые", isSelected: filterStatus == "closed") { filterStatus = "closed" }
                }
                .padding(.horizontal).padding(.vertical, 12)
                .background(Color(.systemGroupedBackground))

                if viewModel.isLoading && viewModel.votes.isEmpty {
                    Spacer(); ProgressView(); Spacer()
                } else if let err = viewModel.errorMessage, viewModel.votes.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle").font(.system(size: 40)).foregroundColor(.orange)
                        Text(err).font(.subheadline).foregroundColor(.secondary).multilineTextAlignment(.center).padding(.horizontal)
                        Button("Повторить") { Task { await viewModel.load(session: session) } }.buttonStyle(.borderedProminent)
                    }.frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if filtered.isEmpty {
                    Spacer()
                    VStack(spacing: 12) {
                        Image(systemName: "checkmark.square").font(.system(size: 48)).foregroundColor(.secondary)
                        Text("Нет голосований").foregroundColor(.secondary)
                        Button("Создать первое") { showCreate = true }
                            .font(.subheadline).foregroundColor(accent)
                    }
                    Spacer()
                } else {
                    List {
                        ForEach(filtered) { vote in
                            Button { selectedVote = vote } label: {
                                ChairmanVoteRowView(vote: vote)
                            }
                            .buttonStyle(.plain)
                            .swipeActions(edge: .trailing, allowsFullSwipe: false) {
                                Button(role: .destructive) {
                                    Task { await viewModel.delete(session: session, id: vote.id) }
                                } label: { Label("Удалить", systemImage: "trash") }

                                if vote.isActive {
                                    Button {
                                        Task { await viewModel.close(session: session, id: vote.id) }
                                    } label: { Label("Завершить", systemImage: "lock") }
                                    .tint(.orange)
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                    .refreshable { await viewModel.load(session: session) }
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Голосования")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button { showCreate = true } label: {
                        Image(systemName: "plus").foregroundColor(accent)
                    }
                }
            }
            .sheet(isPresented: $showCreate) {
                CreateVoteSheet(viewModel: viewModel).environmentObject(session)
            }
            .sheet(item: $selectedVote) { vote in
                ChairmanVoteResultsSheet(vote: vote).environmentObject(session)
            }
            .overlay {
                if let msg = viewModel.actionMessage {
                    VStack {
                        Spacer()
                        Text(msg).font(.subheadline).padding(.horizontal, 20).padding(.vertical, 12)
                            .background(Color(.systemGray6)).cornerRadius(12).shadow(radius: 4).padding(.bottom, 90)
                    }
                    .onAppear { DispatchQueue.main.asyncAfter(deadline: .now() + 2) { viewModel.actionMessage = nil } }
                }
            }
        }
        .task { await viewModel.load(session: session) }
    }
}

// MARK: - Row

private struct ChairmanVoteRowView: View {
    let vote: VoteItem

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                Text(vote.isActive ? "Активно" : "Завершено")
                    .font(.caption).fontWeight(.medium)
                    .padding(.horizontal, 8).padding(.vertical, 3)
                    .background((vote.isActive ? Color.green : Color.secondary).opacity(0.12))
                    .foregroundColor(vote.isActive ? .green : .secondary)
                    .cornerRadius(8)
                if vote.is_anonymous {
                    Text("Анонимное").font(.caption).padding(.horizontal, 8).padding(.vertical, 3)
                        .background(Color.blue.opacity(0.1)).foregroundColor(.blue).cornerRadius(8)
                }
                Spacer()
                Text("\(vote.total_votes) гол.").font(.caption2).foregroundColor(.secondary)
            }
            Text(vote.title).font(.subheadline).fontWeight(.semibold)
            HStack(spacing: 4) {
                Image(systemName: "list.bullet").font(.caption2).foregroundColor(.secondary)
                Text("\(vote.options.count) вариантов").font(.caption).foregroundColor(.secondary)
                if let endsAt = vote.ends_at_formatted {
                    Text("· до \(endsAt)").font(.caption).foregroundColor(.orange)
                }
            }
        }
        .padding(.vertical, 4)
    }
}

// MARK: - Results Sheet

private struct ChairmanVoteResultsSheet: View {
    let vote: VoteItem
    @EnvironmentObject private var session: SessionViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var detailVote: VoteItem?
    @State private var isLoading = true

    private let accent = Color(red: 0.18, green: 0.35, blue: 0.85)

    var body: some View {
        NavigationView {
            ScrollView {
                if isLoading {
                    HStack { Spacer(); ProgressView(); Spacer() }.padding(.top, 40)
                } else if let v = detailVote {
                    VStack(alignment: .leading, spacing: 16) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text(v.title).font(.title3).fontWeight(.bold)
                            if let desc = v.description, !desc.isEmpty {
                                Text(desc).font(.subheadline).foregroundColor(.secondary)
                            }
                            HStack {
                                Text(v.isActive ? "Активно" : "Завершено")
                                    .font(.caption).padding(.horizontal, 8).padding(.vertical, 3)
                                    .background((v.isActive ? Color.green : Color.secondary).opacity(0.12))
                                    .foregroundColor(v.isActive ? .green : .secondary).cornerRadius(8)
                                Text("\(v.total_votes) голосов").font(.caption).foregroundColor(.secondary)
                            }
                        }
                        .padding()
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(Color(.systemBackground)).cornerRadius(16)
                        .shadow(color: .black.opacity(0.05), radius: 8, x: 0, y: 2)

                        ForEach(v.options) { opt in
                            VStack(alignment: .leading, spacing: 8) {
                                HStack {
                                    Text(opt.text).font(.subheadline).fontWeight(.medium)
                                    Spacer()
                                    Text("\(opt.percentage)%").font(.subheadline).fontWeight(.semibold).foregroundColor(accent)
                                }
                                GeometryReader { geo in
                                    ZStack(alignment: .leading) {
                                        RoundedRectangle(cornerRadius: 6).fill(Color(.systemFill)).frame(height: 10)
                                        RoundedRectangle(cornerRadius: 6).fill(accent)
                                            .frame(width: geo.size.width * CGFloat(opt.percentage) / 100, height: 10)
                                    }
                                }.frame(height: 10)
                                Text("\(opt.votes_count) чел.").font(.caption).foregroundColor(.secondary)

                                if let voters = opt.voters, !voters.isEmpty, !v.is_anonymous {
                                    VStack(alignment: .leading, spacing: 4) {
                                        ForEach(voters) { voter in
                                            HStack(spacing: 6) {
                                                Image(systemName: "person.circle").font(.caption).foregroundColor(.secondary)
                                                Text(voter.name).font(.caption).foregroundColor(.secondary)
                                            }
                                        }
                                    }
                                    .padding(.top, 4)
                                }
                            }
                            .padding()
                            .background(Color(.systemBackground)).cornerRadius(12)
                            .shadow(color: .black.opacity(0.04), radius: 6, x: 0, y: 1)
                        }
                    }
                    .padding()
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Результаты")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Готово") { dismiss() }
                }
            }
        }
        .task {
            guard let token = session.accessToken else { return }
            do {
                let resp = try await APIClient.shared.getVoteResults(accessToken: token, id: vote.id)
                detailVote = resp.data
            } catch { detailVote = vote }
            isLoading = false
        }
    }
}

// MARK: - Create Sheet

private struct CreateVoteSheet: View {
    @ObservedObject var viewModel: ChairmanVotesViewModel
    @EnvironmentObject var session: SessionViewModel
    @Environment(\.dismiss) private var dismiss

    @State private var title = ""
    @State private var description = ""
    @State private var isAnonymous = true
    @State private var hasEndDate = false
    @State private var endDate = Date().addingTimeInterval(7 * 24 * 3600)
    @State private var options: [String] = ["", ""]
    @State private var isLoading = false
    @State private var error: String? = nil

    private let accent = Color(red: 0.18, green: 0.35, blue: 0.85)

    var canSubmit: Bool {
        !title.trimmingCharacters(in: .whitespaces).isEmpty &&
        options.filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }.count >= 2
    }

    var body: some View {
        NavigationView {
            Form {
                Section("Голосование") {
                    TextField("Название *", text: $title)
                    TextField("Описание (необязательно)", text: $description, axis: .vertical).lineLimit(2...4)
                }

                Section("Настройки") {
                    Toggle("Анонимное голосование", isOn: $isAnonymous)
                    Toggle("Установить срок окончания", isOn: $hasEndDate)
                    if hasEndDate {
                        DatePicker("Дата окончания", selection: $endDate, in: Date()..., displayedComponents: [.date, .hourAndMinute])
                    }
                }

                Section {
                    ForEach(options.indices, id: \.self) { i in
                        HStack {
                            TextField("Вариант \(i + 1) *", text: Binding(
                                get: { options[i] },
                                set: { options[i] = $0 }
                            ))
                            if options.count > 2 {
                                Button { options.remove(at: i) } label: {
                                    Image(systemName: "minus.circle.fill").foregroundColor(.red)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                    Button {
                        options.append("")
                    } label: {
                        Label("Добавить вариант", systemImage: "plus.circle")
                            .foregroundColor(accent)
                    }
                } header: {
                    Text("Варианты ответов (минимум 2)")
                }

                if let err = error {
                    Section {
                        Text(err).foregroundColor(.red).font(.caption)
                    }
                }
            }
            .navigationTitle("Новое голосование")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarLeading) {
                    Button("Отмена") { dismiss() }
                }
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Создать") { submit() }
                        .disabled(!canSubmit || isLoading)
                        .fontWeight(.semibold)
                        .foregroundColor(canSubmit ? accent : .secondary)
                }
            }
            .overlay {
                if isLoading { Color.black.opacity(0.1).ignoresSafeArea().overlay(ProgressView()) }
            }
        }
    }

    private func submit() {
        error = nil
        let cleanOptions = options.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        guard cleanOptions.count >= 2 else { error = "Минимум 2 варианта ответа"; return }

        isLoading = true
        Task {
            let endsAt = hasEndDate ? Int(endDate.timeIntervalSince1970) : nil
            let ok = await viewModel.create(
                session: session,
                title: title.trimmingCharacters(in: .whitespaces),
                description: description.trimmingCharacters(in: .whitespaces),
                isAnonymous: isAnonymous,
                options: cleanOptions,
                endsAt: endsAt
            )
            isLoading = false
            if ok { dismiss() } else { error = viewModel.actionMessage }
        }
    }
}

// MARK: - Filter Chip

private struct ChairmanVoteFilterChip: View {
    let label: String
    let isSelected: Bool
    let action: () -> Void
    private let accent = Color(red: 0.18, green: 0.35, blue: 0.85)

    var body: some View {
        Button(action: action) {
            Text(label).font(.subheadline).fontWeight(isSelected ? .semibold : .regular)
                .padding(.horizontal, 14).padding(.vertical, 7)
                .background(isSelected ? accent : Color(.secondarySystemFill))
                .foregroundColor(isSelected ? .white : .primary)
                .cornerRadius(20)
        }
    }
}
