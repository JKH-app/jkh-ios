import SwiftUI

struct AdminUsersView: View {
    @EnvironmentObject private var session: SessionViewModel
    @StateObject private var viewModel = AdminUsersViewModel()
    @State private var deleteTarget: AdminUserItem?
    @State private var roleChangeTarget: AdminUserItem?

    private let accent = Color(red: 0.18, green: 0.35, blue: 0.85)

    var body: some View {
        NavigationView {
            VStack(spacing: 0) {
                if viewModel.isLoading && viewModel.users.isEmpty {
                    Spacer(); ProgressView(); Spacer()
                } else if let errorMsg = viewModel.errorMessage, viewModel.users.isEmpty {
                    VStack(spacing: 16) {
                        Image(systemName: "exclamationmark.triangle")
                            .font(.system(size: 40))
                            .foregroundColor(.orange)
                        Text(errorMsg)
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal)
                        Button("Повторить") {
                            Task { await viewModel.load(session: session) }
                        }
                        .buttonStyle(.borderedProminent)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else if viewModel.users.isEmpty {
                    VStack(spacing: 12) {
                        Image(systemName: "person.3")
                            .font(.system(size: 48))
                            .foregroundColor(.secondary)
                        Text("Нет пользователей")
                            .foregroundColor(.secondary)
                    }
                    .frame(maxWidth: .infinity, maxHeight: .infinity)
                } else {
                    List {
                        ForEach(viewModel.filtered) { user in
                            AdminUserRow(
                                user: user,
                                onDelete: { deleteTarget = user },
                                onRoleChange: { roleChangeTarget = user }
                            )
                        }
                    }
                    .listStyle(.insetGrouped)
                    .searchable(text: $viewModel.searchText, prompt: "Поиск по имени или email")
                    .refreshable { await viewModel.load(session: session) }
                }
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Пользователи")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Text("\(viewModel.users.count)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
            }
            .confirmationDialog("Удалить пользователя?", isPresented: Binding(
                get: { deleteTarget != nil },
                set: { if !$0 { deleteTarget = nil } }
            ), titleVisibility: .visible) {
                Button("Удалить \(deleteTarget?.name ?? "")", role: .destructive) {
                    if let t = deleteTarget {
                        Task { await viewModel.deleteUser(session: session, id: t.id) }
                    }
                    deleteTarget = nil
                }
                Button("Отмена", role: .cancel) { deleteTarget = nil }
            }
            .confirmationDialog("Изменить роль", isPresented: Binding(
                get: { roleChangeTarget != nil },
                set: { if !$0 { roleChangeTarget = nil } }
            ), titleVisibility: .visible) {
                Button("Пользователь") {
                    if let t = roleChangeTarget {
                        Task { await viewModel.updateUserRole(session: session, id: t.id, role: "user") }
                    }
                    roleChangeTarget = nil
                }
                Button("Председатель") {
                    if let t = roleChangeTarget {
                        Task { await viewModel.updateUserRole(session: session, id: t.id, role: "chairman") }
                    }
                    roleChangeTarget = nil
                }
                Button("Администратор") {
                    if let t = roleChangeTarget {
                        Task { await viewModel.updateUserRole(session: session, id: t.id, role: "admin") }
                    }
                    roleChangeTarget = nil
                }
                Button("Отмена", role: .cancel) { roleChangeTarget = nil }
            }
            .overlay {
                if let msg = viewModel.actionMessage {
                    VStack {
                        Spacer()
                        Text(msg)
                            .font(.subheadline)
                            .padding(.horizontal, 20)
                            .padding(.vertical, 12)
                            .background(Color(.systemGray6))
                            .cornerRadius(12)
                            .shadow(radius: 4)
                            .padding(.bottom, 90)
                    }
                    .onAppear {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 2) {
                            viewModel.actionMessage = nil
                        }
                    }
                }
            }
        }
        .task { await viewModel.load(session: session) }
    }
}

private struct AdminUserRow: View {
    let user: AdminUserItem
    let onDelete: () -> Void
    let onRoleChange: () -> Void

    var roleColor: Color {
        switch user.role {
        case "admin": return .red
        case "chairman": return .blue
        default: return .secondary
        }
    }

    var roleLabel: String {
        switch user.role {
        case "admin": return "Администратор"
        case "chairman": return "Председатель"
        default: return "Пользователь"
        }
    }


    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text(user.name)
                        .font(.subheadline)
                        .fontWeight(.semibold)
                    Text(user.email)
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                Spacer()
                Text(roleLabel)
                    .font(.caption)
                    .fontWeight(.medium)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(roleColor.opacity(0.12))
                    .foregroundColor(roleColor)
                    .cornerRadius(8)
            }

            HStack(spacing: 12) {
                if let phone = user.phone {
                    Label(phone, systemImage: "phone")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                if let jk = user.jk_name {
                    Label(jk, systemImage: "building.2")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
        }
        .padding(.vertical, 4)
        .swipeActions(edge: .trailing, allowsFullSwipe: false) {
            Button(role: .destructive, action: onDelete) {
                Label("Удалить", systemImage: "trash")
            }
            Button(action: onRoleChange) {
                Label("Роль", systemImage: "person.badge.key")
            }
            .tint(.blue)
        }
    }
}
