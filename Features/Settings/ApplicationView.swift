import SwiftUI

struct ApplicationView: View {
    @StateObject private var viewModel = ApplicationViewModel()
    @EnvironmentObject private var session: SessionViewModel
    @Environment(\.dismiss) private var dismiss
    @State private var showAddressPicker = false
    @State private var showSuccessAlert = false
    @State private var appeared = false

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            ScrollView {
                VStack(spacing: 18) {
                    // Тип недвижимости
                    formSection(title: "Тип недвижимости", subtitle: "Выберите объект") {
                        HStack(spacing: 8) {
                            ForEach(ApplicationViewModel.PropertyType.allCases, id: \.self) { type in
                                PropertyTypeButton(
                                    title: type.rawValue,
                                    isSelected: viewModel.selectedPropertyType == type
                                ) {
                                    Haptics.light()
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                        viewModel.selectPropertyType(type)
                                    }
                                }
                            }
                        }
                    }

                    // Адрес объекта
                    formSection(title: "Адрес объекта", subtitle: "Найдите свой ЖК") {
                        Button {
                            Haptics.light()
                            showAddressPicker = true
                        } label: {
                            HStack(spacing: 10) {
                                Image(systemName: "mappin.and.ellipse")
                                    .font(.system(size: 14))
                                    .foregroundColor(AppTheme.accent)
                                Text(viewModel.selectedAddress.isEmpty ? "Укажите адрес объекта" : viewModel.selectedAddress)
                                    .font(.system(size: 14))
                                    .foregroundColor(viewModel.selectedAddress.isEmpty ? AppTheme.textTertiary : AppTheme.textPrimary)
                                    .multilineTextAlignment(.leading)
                                    .lineLimit(2)
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundColor(AppTheme.textTertiary)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 14)
                            .background(AppTheme.card)
                            .cornerRadius(AppTheme.radiusM)
                            .overlay(
                                RoundedRectangle(cornerRadius: AppTheme.radiusM)
                                    .stroke(AppTheme.cardBorder.opacity(0.5), lineWidth: 0.5)
                            )
                        }
                    }

                    if viewModel.selectedPropertyType == .apartment {
                        formSection(title: "Номер квартиры") {
                            HStack(spacing: 10) {
                                Image(systemName: "number")
                                    .font(.system(size: 14))
                                    .foregroundColor(AppTheme.textSecondary)
                                TextField(
                                    "",
                                    text: $viewModel.apartmentNumber,
                                    prompt: Text("Например, 42").foregroundColor(AppTheme.textTertiary)
                                )
                                .font(.system(size: 14))
                                .foregroundColor(AppTheme.textPrimary)
                                .tint(AppTheme.accent)
                                .keyboardType(.numberPad)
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
                    }

                    formSection(title: "Кем являетесь?") {
                        HStack(spacing: 8) {
                            ForEach(ApplicationViewModel.UserRole.allCases, id: \.self) { role in
                                UserRoleButton(
                                    title: role.rawValue,
                                    isSelected: viewModel.selectedUserRole == role
                                ) {
                                    Haptics.light()
                                    withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
                                        viewModel.selectUserRole(role)
                                    }
                                }
                            }
                        }
                    }

                    if let errorMessage = viewModel.errorMessage {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .font(.system(size: 13))
                            Text(errorMessage)
                                .font(.system(size: 13))
                                .multilineTextAlignment(.leading)
                            Spacer()
                        }
                        .foregroundColor(AppTheme.danger)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(AppTheme.danger.opacity(0.08))
                        .cornerRadius(AppTheme.radiusS)
                        .overlay(
                            RoundedRectangle(cornerRadius: AppTheme.radiusS)
                                .stroke(AppTheme.danger.opacity(0.2), lineWidth: 0.5)
                        )
                        .padding(.horizontal, 20)
                    }

                    AppButton(
                        title: "Отправить",
                        isLoading: viewModel.isLoading,
                        style: .primary
                    ) {
                        Task {
                            await viewModel.submit()
                            if viewModel.isSuccess {
                                Haptics.success()
                                showSuccessAlert = true
                            }
                        }
                    }
                    .padding(.horizontal, 20)
                    .padding(.top, 4)
                    .disabled(viewModel.isLoading)
                }
                .padding(.vertical, 12)
                .opacity(appeared ? 1 : 0)
                .offset(y: appeared ? 0 : 12)
            }
            .scrollIndicators(.hidden)
        }
        .toolbar {
            ToolbarItem(placement: .principal) {
                VStack(spacing: 1) {
                    Text("Заявка")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundColor(AppTheme.textPrimary)
                    Text("на добавление в ЖК")
                        .font(.system(size: 11))
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .sheet(isPresented: $showAddressPicker) {
            AddressPickerView(selectedAddress: $viewModel.selectedAddress, selectedComplexId: $viewModel.selectedComplexId)
        }
        .alert("Заявка отправлена", isPresented: $showSuccessAlert) {
            Button("OK") { dismiss() }
        } message: {
            Text("Ваша заявка успешно отправлена")
        }
        .onAppear {
            viewModel.attach(session: session)
            withAnimation(.spring(response: 0.45, dampingFraction: 0.85)) {
                appeared = true
            }
        }
    }

    @ViewBuilder
    private func formSection<Content: View>(title: String, subtitle: String? = nil, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                Text(title.uppercased())
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(AppTheme.textSecondary)
                    .tracking(0.8)
                if let subtitle = subtitle {
                    Text(subtitle)
                        .font(.system(size: 12))
                        .foregroundColor(AppTheme.textTertiary)
                }
            }
            content()
        }
        .padding(.horizontal, 20)
    }
}

// MARK: - Buttons

struct PropertyTypeButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                .foregroundColor(isSelected ? .white : AppTheme.textSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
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

struct UserRoleButton: View {
    let title: String
    let isSelected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 13, weight: isSelected ? .semibold : .medium))
                .foregroundColor(isSelected ? .white : AppTheme.textSecondary)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(maxWidth: .infinity)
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

// MARK: - Address Picker

struct AddressPickerView: View {
    @Binding var selectedAddress: String
    @Binding var selectedComplexId: String
    @Environment(\.dismiss) private var dismiss
    @State private var searchText: String = ""
    @State private var complexes: [ResidentialComplex] = []
    @State private var isLoading: Bool = false
    @State private var errorMessage: String?
    @State private var searchTask: Task<Void, Never>?

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                VStack(spacing: 0) {
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(.system(size: 13))
                            .foregroundColor(AppTheme.textSecondary)
                        TextField(
                            "",
                            text: $searchText,
                            prompt: Text("Поиск адреса").foregroundColor(AppTheme.textTertiary)
                        )
                        .font(.system(size: 14))
                        .foregroundColor(AppTheme.textPrimary)
                        .tint(AppTheme.accent)
                        if !searchText.isEmpty {
                            Button {
                                searchText = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .font(.system(size: 14))
                                    .foregroundColor(AppTheme.textTertiary)
                            }
                        }
                    }
                    .padding(.horizontal, 14)
                    .frame(height: 44)
                    .background(AppTheme.card)
                    .cornerRadius(AppTheme.radiusM)
                    .overlay(
                        RoundedRectangle(cornerRadius: AppTheme.radiusM)
                            .stroke(AppTheme.cardBorder.opacity(0.5), lineWidth: 0.5)
                    )
                    .padding(.horizontal, 20)
                    .padding(.top, 12)
                    .padding(.bottom, 12)
                    .onChange(of: searchText) { oldValue, newValue in
                        searchTask?.cancel()
                        searchTask = Task {
                            try? await Task.sleep(nanoseconds: 500_000_000)
                            if !Task.isCancelled {
                                await loadComplexes(search: newValue)
                            }
                        }
                    }

                    if isLoading {
                        ProgressView()
                            .tint(AppTheme.accent)
                            .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if let error = errorMessage {
                        VStack(spacing: 12) {
                            ZStack {
                                Circle().fill(AppTheme.danger.opacity(0.10))
                                    .frame(width: 72, height: 72)
                                Image(systemName: "exclamationmark.triangle")
                                    .font(.system(size: 26))
                                    .foregroundColor(AppTheme.danger)
                            }
                            Text(error)
                                .font(.system(size: 13))
                                .foregroundColor(AppTheme.textSecondary)
                                .multilineTextAlignment(.center)
                            AppButton(title: "Повторить", style: .secondary) {
                                Task { await loadComplexes(search: searchText) }
                            }
                            .frame(maxWidth: 180)
                        }
                        .padding(20)
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    } else if complexes.isEmpty {
                        EmptyStateView(icon: "magnifyingglass", title: "Ничего не найдено")
                    } else {
                        ScrollView {
                            LazyVStack(spacing: 8) {
                                ForEach(complexes) { complex in
                                    Button {
                                        Haptics.light()
                                        selectedAddress = "\(complex.name), \(complex.address)"
                                        selectedComplexId = complex.id
                                        dismiss()
                                    } label: {
                                        AppCard(padding: 12) {
                                            HStack(spacing: 10) {
                                                AccentIconBubble(systemName: "building.2", size: 36, iconSize: 14)
                                                VStack(alignment: .leading, spacing: 3) {
                                                    Text(complex.name)
                                                        .font(.system(size: 14, weight: .semibold))
                                                        .foregroundColor(AppTheme.textPrimary)
                                                    Text(complex.address)
                                                        .font(.system(size: 12))
                                                        .foregroundColor(AppTheme.textSecondary)
                                                        .lineLimit(2)
                                                }
                                                Spacer()
                                                Image(systemName: "chevron.right")
                                                    .font(.system(size: 11, weight: .semibold))
                                                    .foregroundColor(AppTheme.textTertiary)
                                            }
                                        }
                                    }
                                    .buttonStyle(.plain)
                                }
                            }
                            .padding(.horizontal, 20)
                            .padding(.bottom, 20)
                        }
                        .scrollIndicators(.hidden)
                    }
                }
            }
            .navigationTitle("Выберите адрес")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Отмена") { dismiss() }
                        .foregroundColor(AppTheme.accent)
                }
            }
            .onAppear {
                Task { await loadComplexes(search: "") }
            }
        }
    }

    @MainActor
    private func loadComplexes(search: String) async {
        isLoading = true
        errorMessage = nil

        do {
            let response = try await APIClient.shared.searchResidentialComplexes(search: search)
            if response.success, let data = response.data {
                self.complexes = data
            } else {
                self.errorMessage = response.message ?? "Не удалось загрузить список ЖК"
            }
            self.isLoading = false
        } catch {
            self.errorMessage = "Ошибка загрузки: \(error.localizedDescription)"
            self.isLoading = false
        }
    }
}

#Preview {
    NavigationStack {
        ApplicationView()
            .environmentObject(SessionViewModel())
    }
}
