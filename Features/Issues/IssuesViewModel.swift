import Foundation
import Combine
import SwiftUI
import UIKit

@MainActor
final class IssuesViewModel: ObservableObject {
    @Published var issues: [IssueItem] = []
    @Published var isLoading: Bool = false
    @Published var toast: Toast?
    @Published var selectedCategory: IssueCategory? = nil

    weak var session: SessionViewModel?

    func attach(session: SessionViewModel) {
        self.session = session
    }

    var filtered: [IssueItem] {
        guard let cat = selectedCategory else { return issues }
        return issues.filter { $0.category == cat.rawValue }
    }

    func loadIssues() async {
        if DemoMode.shared.isActive {
            withAnimation { issues = DemoMode.mockIssues }
            return
        }

        guard let token = session?.accessToken else {
            toast = Toast("Требуется авторизация", style: .error)
            return
        }

        isLoading = true
        defer { isLoading = false }

        do {
            let response = try await APIClient.shared.getIssues(accessToken: token)
            withAnimation { issues = response.data }
        } catch {
            toast = Toast(error.localizedDescription, style: .error)
        }
    }

    func createIssue(
        title: String,
        description: String?,
        category: IssueCategory,
        priority: IssuePriority,
        address: String?,
        photos: [UIImage],
        videos: [APIClient.IssueVideoUpload] = []
    ) async -> Bool {
        if DemoMode.shared.isActive {
            Haptics.success()
            toast = Toast(priority == .emergency ? "Экстренная заявка отправлена" : "Заявка отправлена", style: .success)
            return true
        }

        guard let token = session?.accessToken else {
            toast = Toast("Требуется авторизация", style: .error)
            return false
        }

        let trimmedTitle = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedTitle.isEmpty else {
            toast = Toast("Введите заголовок", style: .error)
            return false
        }

        let photoData: [Data] = photos.compactMap { $0.jpegData(compressionQuality: 0.7) }

        let descTrim = description?.trimmingCharacters(in: .whitespacesAndNewlines)
        let addrTrim = address?.trimmingCharacters(in: .whitespacesAndNewlines)

        do {
            _ = try await APIClient.shared.createIssue(
                title: trimmedTitle,
                description: (descTrim?.isEmpty == false) ? descTrim : nil,
                category: category.rawValue,
                priority: priority.rawValue,
                address: (addrTrim?.isEmpty == false) ? addrTrim : nil,
                photos: photoData,
                videos: videos,
                accessToken: token
            )
            Haptics.success()
            toast = Toast(priority == .emergency ? "Экстренная заявка отправлена" : "Заявка отправлена", style: .success)
            await loadIssues()
            return true
        } catch {
            Haptics.error()
            toast = Toast(error.localizedDescription, style: .error)
            return false
        }
    }
}
