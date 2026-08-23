import Foundation
import Combine
import SwiftUI

@MainActor
final class WorkersViewModel: ObservableObject {
    @Published var workers: [WorkerProfile] = []
    @Published var isLoading: Bool = false
    @Published var toast: Toast?
    @Published var selectedFilter: WorkerSpec? = nil

    weak var session: SessionViewModel?

    func attach(session: SessionViewModel) {
        self.session = session
    }

    func setFilter(_ spec: WorkerSpec?) {
        guard selectedFilter != spec else { return }
        selectedFilter = spec
        Task { await load() }
    }

    func load() async {
        guard let token = session?.accessToken else {
            toast = Toast("Требуется авторизация", style: .error)
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let response = try await APIClient.shared.getWorkers(
                accessToken: token,
                specialization: selectedFilter?.rawValue,
                isAvailable: nil
            )
            withAnimation { workers = response.data }
        } catch {
            toast = Toast(error.localizedDescription, style: .error)
        }
    }

    func createRequest(workerId: String, type: String, description: String?, address: String?) async -> Bool {
        guard let token = session?.accessToken else {
            toast = Toast("Требуется авторизация", style: .error)
            return false
        }

        do {
            _ = try await APIClient.shared.createWorkerRequest(
                workerId: workerId,
                type: type,
                description: description,
                address: address,
                accessToken: token
            )
            Haptics.success()
            toast = Toast("Заявка отправлена", style: .success)
            return true
        } catch {
            Haptics.error()
            toast = Toast(error.localizedDescription, style: .error)
            return false
        }
    }
}
