import SwiftUI

struct AdminDashboardView: View {
    @EnvironmentObject private var session: SessionViewModel
    @StateObject private var viewModel = AdminDashboardViewModel()

    private let accent = Color(red: 0.18, green: 0.35, blue: 0.85)

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Панель администратора")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                        Text(session.user?.name ?? "Администратор")
                            .font(.title2)
                            .fontWeight(.bold)
                    }
                    .padding(.horizontal)
                    .padding(.top, 8)

                    if viewModel.isLoading {
                        HStack { Spacer(); ProgressView(); Spacer() }
                            .padding(.top, 40)
                    } else if let stats = viewModel.stats {
                        LazyVGrid(columns: [GridItem(.flexible()), GridItem(.flexible())], spacing: 12) {
                            AdminStatCard(icon: "person.3.fill", color: accent,
                                         value: "\(stats.users_count)", label: "Пользователей")
                            AdminStatCard(icon: "building.2.fill", color: .teal,
                                         value: "\(stats.jk_count)", label: "Жилых комплексов")
                            AdminStatCard(icon: "clock.badge.exclamationmark", color: .orange,
                                         value: "\(stats.pending_applications_count)", label: "Заявок")
                            AdminStatCard(icon: "calendar", color: .green,
                                         value: "\(stats.events_count)", label: "Событий")
                            AdminStatCard(icon: "person.badge.key.fill", color: .purple,
                                         value: "\(stats.chairmen_count)", label: "Председателей")
                        }
                        .padding(.horizontal)
                    } else {
                        VStack(spacing: 16) {
                            Image(systemName: "exclamationmark.triangle")
                                .font(.system(size: 40))
                                .foregroundColor(.orange)
                            if let error = viewModel.errorMessage {
                                Text(error)
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                                    .multilineTextAlignment(.center)
                                    .padding(.horizontal)
                            }
                            Button("Повторить") {
                                Task { await viewModel.load(session: session) }
                            }
                            .buttonStyle(.borderedProminent)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.top, 40)
                    }

                    Spacer()
                }
                .padding(.vertical)
            }
            .background(Color(.systemGroupedBackground))
            .navigationTitle("Администрирование")
            .navigationBarTitleDisplayMode(.large)
            .refreshable { await viewModel.load(session: session) }
            .task { await viewModel.load(session: session) }
        }
    }
}

private struct AdminStatCard: View {
    let icon: String
    let color: Color
    let value: String
    let label: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: icon)
                .font(.title2)
                .foregroundColor(color)
            Text(value)
                .font(.title)
                .fontWeight(.bold)
            Text(label)
                .font(.caption)
                .foregroundColor(.secondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding()
        .background(Color(.systemBackground))
        .cornerRadius(16)
        .shadow(color: .black.opacity(0.06), radius: 8, x: 0, y: 2)
    }
}
