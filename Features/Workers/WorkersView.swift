import SwiftUI

// MARK: - Backwards compatibility alias
// WorkersTheme был отдельной палитрой; теперь это псевдоним к AppTheme.

enum WorkersTheme {
    static var bg: Color { AppTheme.bg }
    static var card: Color { AppTheme.card }
    static var accent: Color { AppTheme.accent }
    static var muted: Color { AppTheme.textSecondary }
}

// MARK: - WorkersView

struct WorkersView: View {
    @EnvironmentObject private var session: SessionViewModel
    @EnvironmentObject private var viewModel: WorkersViewModel
    @State private var selectedWorker: WorkerProfile?
    @State private var showRequestSheet = false
    @State private var appeared = false

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            ScrollView {
                LazyVStack(spacing: 16) {
                    header
                        .padding(.horizontal, 20)
                        .padding(.top, 12)

                    filterChips

                    if viewModel.isLoading && viewModel.workers.isEmpty {
                        SkeletonList(count: 4)
                    } else if viewModel.workers.isEmpty {
                        WorkersEmptyState()
                            .padding(.top, 40)
                    } else {
                        ForEach(Array(viewModel.workers.enumerated()), id: \.element.id) { index, worker in
                            WorkerCard(worker: worker) {
                                Haptics.light()
                                selectedWorker = worker
                                showRequestSheet = true
                            }
                            .padding(.horizontal, 20)
                            .opacity(appeared ? 1 : 0)
                            .offset(y: appeared ? 0 : 12)
                            .animation(
                                .spring(response: 0.4, dampingFraction: 0.85).delay(Double(index) * 0.04),
                                value: appeared
                            )
                        }
                    }

                    Color.clear.frame(height: 24)
                }
            }
            .scrollIndicators(.hidden)
            .refreshable { await viewModel.load() }
        }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showRequestSheet) {
            if let worker = selectedWorker {
                WorkerRequestSheet(worker: worker) { type, description, address in
                    let ok = await viewModel.createRequest(
                        workerId: worker.id,
                        type: type,
                        description: description,
                        address: address
                    )
                    if ok { showRequestSheet = false }
                    return ok
                }
            }
        }
        .toast($viewModel.toast)
        .onAppear { viewModel.attach(session: session) }
        .task {
            if viewModel.workers.isEmpty {
                await viewModel.load()
            }
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                appeared = true
            }
        }
    }

    // MARK: - Header

    private var header: some View {
        HStack(alignment: .center) {
            VStack(alignment: .leading, spacing: 3) {
                Text("Мастера")
                    .font(.system(size: 22, weight: .bold))
                    .foregroundColor(AppTheme.textPrimary)
                Text("Найдите специалиста рядом")
                    .font(.system(size: 12))
                    .foregroundColor(AppTheme.textSecondary)
            }
            Spacer()
            NavigationLink {
                MyWorkerRequestsView()
            } label: {
                Image(systemName: "list.bullet.clipboard")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(AppTheme.accent)
                    .frame(width: 40, height: 40)
                    .background(AppTheme.card)
                    .clipShape(Circle())
                    .overlay(
                        Circle().stroke(AppTheme.cardBorder.opacity(0.5), lineWidth: 0.5)
                    )
            }
        }
    }

    // MARK: - Filter chips

    private var filterChips: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                WorkerFilterChip(emoji: "✨", title: "Все",
                                 isSelected: viewModel.selectedFilter == nil) {
                    Haptics.light()
                    viewModel.setFilter(nil)
                }
                ForEach(WorkerSpec.allCases, id: \.self) { spec in
                    WorkerFilterChip(emoji: spec.emoji, title: spec.label,
                                     isSelected: viewModel.selectedFilter == spec) {
                        Haptics.light()
                        viewModel.setFilter(spec)
                    }
                }
            }
            .padding(.horizontal, 20)
        }
    }
}

// MARK: - FilterChip

struct WorkerFilterChip: View {
    let emoji: String
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 5) {
                Text(emoji)
                    .font(.system(size: 13))
                Text(title)
                    .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
            }
            .foregroundColor(isSelected ? .white : AppTheme.textSecondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                Group {
                    if isSelected {
                        AnyView(AppTheme.accentGradient)
                    } else {
                        AnyView(AppTheme.card)
                    }
                }
            )
            .cornerRadius(AppTheme.radiusS)
            .overlay(
                isSelected
                    ? nil
                    : RoundedRectangle(cornerRadius: AppTheme.radiusS)
                        .stroke(AppTheme.cardBorder.opacity(0.5), lineWidth: 0.5)
            )
        }
    }
}

// MARK: - WorkerCard

struct WorkerCard: View {
    let worker: WorkerProfile
    let onTap: () -> Void

    var body: some View {
        AppCard(padding: 14) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center, spacing: 12) {
                    InitialsAvatar(name: worker.name ?? "?", size: 46)

                    VStack(alignment: .leading, spacing: 3) {
                        Text(worker.name ?? "Без имени")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(AppTheme.textPrimary)
                            .lineLimit(1)
                        RatingStars(rating: worker.rating, jobs: worker.completedJobs)
                    }

                    Spacer()

                    if worker.isAvailable {
                        HStack(spacing: 4) {
                            Circle().fill(AppTheme.success).frame(width: 6, height: 6)
                            Text("Свободен")
                                .font(.system(size: 10, weight: .semibold))
                        }
                        .foregroundColor(AppTheme.success)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(AppTheme.success.opacity(0.12))
                        .cornerRadius(6)
                    } else {
                        Text("Занят")
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundColor(AppTheme.warning)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 3)
                            .background(AppTheme.warning.opacity(0.12))
                            .cornerRadius(6)
                    }
                }

                if !worker.specializations.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(worker.specializations, id: \.self) { raw in
                                let spec = WorkerSpec(rawValue: raw) ?? .other
                                HStack(spacing: 4) {
                                    Text(spec.emoji)
                                        .font(.system(size: 11))
                                    Text(spec.label)
                                        .font(.system(size: 11, weight: .medium))
                                }
                                .foregroundColor(AppTheme.accent)
                                .padding(.horizontal, 8)
                                .padding(.vertical, 4)
                                .background(AppTheme.accent.opacity(0.08))
                                .cornerRadius(6)
                            }
                        }
                    }
                }

                if let distance = worker.distanceKm {
                    HStack(spacing: 4) {
                        Image(systemName: "location.fill")
                            .font(.system(size: 10))
                        Text(String(format: "%.1f км от вас", distance))
                            .font(.system(size: 11))
                    }
                    .foregroundColor(AppTheme.textSecondary)
                }

                Button(action: onTap) {
                    HStack(spacing: 6) {
                        Image(systemName: "phone.fill")
                            .font(.system(size: 13))
                        Text("Вызвать")
                            .font(.system(size: 14, weight: .semibold))
                    }
                    .foregroundColor(.white)
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 11)
                    .background(worker.isAvailable ? AnyView(AppTheme.accentGradient) : AnyView(AppTheme.cardMuted))
                    .cornerRadius(AppTheme.radiusS)
                }
                .disabled(!worker.isAvailable)
            }
        }
    }
}

// MARK: - RatingStars

struct RatingStars: View {
    let rating: Double
    let jobs: Int?

    var body: some View {
        HStack(spacing: 3) {
            ForEach(0..<5, id: \.self) { i in
                Image(systemName: Double(i) < rating ? "star.fill" : "star")
                    .font(.system(size: 10))
                    .foregroundColor(AppTheme.warning)
            }
            Text(String(format: "%.1f", rating))
                .font(.system(size: 11, weight: .semibold))
                .foregroundColor(AppTheme.textPrimary)
            if let jobs = jobs, jobs > 0 {
                Text("· \(jobs) работ")
                    .font(.system(size: 10))
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
    }
}

// MARK: - Empty state

struct WorkersEmptyState: View {
    var body: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle().fill(AppTheme.accent.opacity(0.08))
                    .frame(width: 88, height: 88)
                Image(systemName: "wrench.and.screwdriver")
                    .font(.system(size: 34, weight: .light))
                    .foregroundColor(AppTheme.accent)
            }
            Text("Мастера не найдены")
                .font(.system(size: 16, weight: .semibold))
                .foregroundColor(AppTheme.textPrimary)
            Text("Попробуйте сменить фильтр")
                .font(.system(size: 13))
                .foregroundColor(AppTheme.textSecondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.horizontal, 20)
    }
}

// MARK: - WorkerRequestSheet

struct WorkerRequestSheet: View {
    let worker: WorkerProfile
    let onSubmit: (String, String?, String?) async -> Bool

    @State private var selectedType: WorkerSpec
    @State private var description: String = ""
    @State private var address: String = ""
    @State private var isSubmitting = false
    @Environment(\.dismiss) private var dismiss

    init(worker: WorkerProfile, onSubmit: @escaping (String, String?, String?) async -> Bool) {
        self.worker = worker
        self.onSubmit = onSubmit
        let first = worker.specializations.first.flatMap(WorkerSpec.init(rawValue:)) ?? .other
        _selectedType = State(initialValue: first)
    }

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        // Карточка мастера
                        AppCard {
                            HStack(spacing: 12) {
                                InitialsAvatar(name: worker.name ?? "?", size: 48)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(worker.name ?? "Мастер")
                                        .font(.system(size: 16, weight: .semibold))
                                        .foregroundColor(AppTheme.textPrimary)
                                    RatingStars(rating: worker.rating, jobs: worker.completedJobs)
                                }
                                Spacer()
                            }
                        }

                        // Тип работы
                        VStack(alignment: .leading, spacing: 10) {
                            SectionTitle(title: "Тип работы")

                            let allowed = worker.specializations.compactMap { WorkerSpec(rawValue: $0) }
                            let opts = allowed.isEmpty ? WorkerSpec.allCases : allowed

                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(opts, id: \.self) { s in
                                        WorkerFilterChip(emoji: s.emoji, title: s.label,
                                                         isSelected: selectedType == s) {
                                            Haptics.light()
                                            withAnimation { selectedType = s }
                                        }
                                    }
                                }
                            }
                        }

                        // Описание
                        VStack(alignment: .leading, spacing: 10) {
                            SectionTitle(title: "Описание задачи")
                            TextEditor(text: $description)
                                .scrollContentBackground(.hidden)
                                .font(.system(size: 14))
                                .foregroundColor(AppTheme.textPrimary)
                                .tint(AppTheme.accent)
                                .frame(minHeight: 96)
                                .padding(10)
                                .background(AppTheme.card)
                                .cornerRadius(AppTheme.radiusM)
                                .overlay(
                                    RoundedRectangle(cornerRadius: AppTheme.radiusM)
                                        .stroke(AppTheme.cardBorder.opacity(0.5), lineWidth: 0.5)
                                )
                        }

                        // Адрес
                        VStack(alignment: .leading, spacing: 10) {
                            SectionTitle(title: "Адрес")
                            HStack(spacing: 10) {
                                Image(systemName: "mappin.and.ellipse")
                                    .font(.system(size: 14))
                                    .foregroundColor(AppTheme.textSecondary)
                                TextField("", text: $address, prompt: Text("Напр., ул. Абая 10, кв. 5").foregroundColor(AppTheme.textTertiary))
                                    .font(.system(size: 14))
                                    .foregroundColor(AppTheme.textPrimary)
                                    .tint(AppTheme.accent)
                            }
                            .padding(.horizontal, 14)
                            .frame(height: 48)
                            .background(AppTheme.card)
                            .cornerRadius(AppTheme.radiusM)
                            .overlay(
                                RoundedRectangle(cornerRadius: AppTheme.radiusM)
                                    .stroke(AppTheme.cardBorder.opacity(0.5), lineWidth: 0.5)
                            )
                        }

                        AppButton(
                            title: "Отправить заявку",
                            isLoading: isSubmitting,
                            style: .primary
                        ) {
                            Task {
                                isSubmitting = true
                                let descTrim = description.trimmingCharacters(in: .whitespacesAndNewlines)
                                let addrTrim = address.trimmingCharacters(in: .whitespacesAndNewlines)
                                _ = await onSubmit(
                                    selectedType.rawValue,
                                    descTrim.isEmpty ? nil : descTrim,
                                    addrTrim.isEmpty ? nil : addrTrim
                                )
                                isSubmitting = false
                            }
                        }
                    }
                    .padding(20)
                }
                .scrollIndicators(.hidden)
            }
            .navigationTitle("Новая заявка")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Отмена") { dismiss() }
                        .foregroundColor(AppTheme.accent)
                }
            }
        }
    }
}

#Preview {
    NavigationStack {
        WorkersView()
            .environmentObject(SessionViewModel())
            .environmentObject(WorkersViewModel())
    }
}
