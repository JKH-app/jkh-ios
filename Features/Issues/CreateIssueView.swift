import SwiftUI
import PhotosUI
import UIKit
import AVKit

private let kMaxPhotos = 10
private let kMaxVideos = 1

struct CreateIssueView: View {
    let onSubmit: (
        _ title: String,
        _ description: String?,
        _ category: IssueCategory,
        _ priority: IssuePriority,
        _ address: String?,
        _ photos: [UIImage],
        _ videos: [APIClient.IssueVideoUpload]
    ) async -> Bool

    @State private var title: String = ""
    @State private var description: String = ""
    @State private var category: IssueCategory = .other
    @State private var address: String = ""

    @State private var photos: [UIImage] = []
    @State private var photoPickerItems: [PhotosPickerItem] = []

    @State private var videos: [APIClient.IssueVideoUpload] = []
    @State private var videoPickerItems: [PhotosPickerItem] = []
    @State private var isLoadingVideo = false

    @State private var isSubmitting = false
    @State private var isEmergencyPath = false

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                ScrollView {
                    VStack(alignment: .leading, spacing: 18) {
                        // Заголовок
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitle(title: "Заголовок")
                            AppCard(padding: 12) {
                                TextField("",
                                          text: $title,
                                          prompt: Text("Кратко опишите проблему").foregroundColor(AppTheme.textSecondary))
                                    .foregroundColor(AppTheme.textPrimary)
                            }
                        }

                        // Описание
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitle(title: "Описание")
                            AppCard(padding: 8) {
                                TextEditor(text: $description)
                                    .scrollContentBackground(.hidden)
                                    .foregroundColor(AppTheme.textPrimary)
                                    .frame(minHeight: 100)
                                    .padding(4)
                            }
                        }

                        // Категория
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitle(title: "Категория")
                            ScrollView(.horizontal, showsIndicators: false) {
                                HStack(spacing: 8) {
                                    ForEach(IssueCategory.allCases, id: \.self) { cat in
                                        categoryButton(cat)
                                    }
                                }
                            }
                        }

                        // Адрес
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitle(title: "Адрес")
                            AppCard(padding: 12) {
                                TextField("",
                                          text: $address,
                                          prompt: Text("Подъезд, этаж, квартира").foregroundColor(AppTheme.textSecondary))
                                    .foregroundColor(AppTheme.textPrimary)
                            }
                        }

                        // Фото
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitle(title: "Фото (до \(kMaxPhotos)) — \(photos.count)/\(kMaxPhotos)")
                            photoGrid
                        }
                        .onChange(of: photoPickerItems) { _, items in
                            Task { await loadPickedPhotos(items) }
                        }

                        // Видео
                        VStack(alignment: .leading, spacing: 8) {
                            SectionTitle(title: "Видео-отчёт (до \(kMaxVideos))")
                            videoSection
                        }
                        .onChange(of: videoPickerItems) { _, items in
                            Task { await loadPickedVideos(items) }
                        }

                        // Кнопки
                        VStack(spacing: 10) {
                            Button {
                                Task { await submit(emergency: false) }
                            } label: {
                                buttonLabel(
                                    title: "Отправить",
                                    systemImage: "paperplane.fill",
                                    color: AppTheme.accent,
                                    showSpinner: isSubmitting && !isEmergencyPath
                                )
                            }
                            .disabled(isSubmitting)

                            Button {
                                Task { await submit(emergency: true) }
                            } label: {
                                buttonLabel(
                                    title: "Экстренная заявка",
                                    systemImage: nil,
                                    color: .red,
                                    showSpinner: isSubmitting && isEmergencyPath
                                )
                            }
                            .disabled(isSubmitting)
                        }
                        .padding(.top, 6)
                    }
                    .padding(20)
                }
            }
            .navigationTitle("Новая заявка")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                            .foregroundColor(AppTheme.textPrimary)
                    }
                }
            }
        }
    }

    // MARK: - Sub-views

    private var photoGrid: some View {
        let columns = [GridItem(.adaptive(minimum: 86, maximum: 100), spacing: 10)]
        return LazyVGrid(columns: columns, spacing: 10) {
            ForEach(Array(photos.enumerated()), id: \.offset) { index, image in
                ZStack(alignment: .topTrailing) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: 88, height: 88)
                        .clipShape(RoundedRectangle(cornerRadius: 10))

                    Button {
                        Haptics.light()
                        withAnimation { photos.remove(at: index) }
                    } label: {
                        Image(systemName: "xmark.circle.fill")
                            .font(.system(size: 18))
                            .foregroundColor(.white)
                            .background(Circle().fill(Color.black.opacity(0.55)))
                    }
                    .offset(x: 6, y: -6)
                }
            }
            if photos.count < kMaxPhotos {
                PhotosPicker(
                    selection: $photoPickerItems,
                    maxSelectionCount: max(1, kMaxPhotos - photos.count),
                    matching: .images
                ) {
                    RoundedRectangle(cornerRadius: 10)
                        .stroke(AppTheme.textSecondary.opacity(0.4),
                                style: StrokeStyle(lineWidth: 1, dash: [4]))
                        .frame(width: 88, height: 88)
                        .overlay(
                            VStack(spacing: 4) {
                                Image(systemName: "camera.fill")
                                    .font(.system(size: 18))
                                Text("Фото")
                                    .font(.system(size: 11))
                            }
                            .foregroundColor(AppTheme.textSecondary)
                        )
                }
            }
        }
    }

    @ViewBuilder
    private var videoSection: some View {
        if let _ = videos.first {
            videoChip
        } else {
            PhotosPicker(
                selection: $videoPickerItems,
                maxSelectionCount: 1,
                matching: .videos
            ) {
                HStack(spacing: 10) {
                    if isLoadingVideo {
                        ProgressView().tint(AppTheme.accent)
                    } else {
                        Image(systemName: "video.fill.badge.plus")
                            .font(.system(size: 20))
                            .foregroundColor(AppTheme.accent)
                    }
                    VStack(alignment: .leading, spacing: 2) {
                        Text(isLoadingVideo ? "Готовим видео…" : "Прикрепить видео")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundColor(AppTheme.textPrimary)
                        Text("MP4 / MOV, до 100 МБ")
                            .font(.system(size: 11))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    Spacer()
                }
                .padding(14)
                .frame(maxWidth: .infinity)
                .background(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(AppTheme.textSecondary.opacity(0.4),
                                style: StrokeStyle(lineWidth: 1, dash: [4]))
                )
            }
            .disabled(isLoadingVideo)
        }
    }

    private var videoChip: some View {
        HStack(spacing: 10) {
            Image(systemName: "video.fill")
                .font(.system(size: 18))
                .foregroundColor(AppTheme.success)
            VStack(alignment: .leading, spacing: 2) {
                Text("Видео прикреплено")
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(AppTheme.textPrimary)
                if let v = videos.first {
                    Text(byteCountString(v.data.count))
                        .font(.system(size: 11))
                        .foregroundColor(AppTheme.textSecondary)
                }
            }
            Spacer()
            Button {
                Haptics.light()
                withAnimation { videos.removeAll() }
            } label: {
                Image(systemName: "xmark.circle.fill")
                    .font(.system(size: 20))
                    .foregroundColor(AppTheme.textSecondary)
            }
        }
        .padding(14)
        .background(AppCardBackground())
    }

    private func categoryButton(_ cat: IssueCategory) -> some View {
        Button {
            Haptics.light()
            withAnimation(.easeInOut(duration: 0.18)) { category = cat }
        } label: {
            Text(cat.label)
                .font(.system(size: 13, weight: .medium))
            .foregroundColor(category == cat ? .white : AppTheme.textSecondary)
            .padding(.horizontal, 12)
            .padding(.vertical, 8)
            .background(
                RoundedRectangle(cornerRadius: 10)
                    .fill(category == cat ? AppTheme.accent : AppTheme.card)
            )
        }
    }

    private func buttonLabel(title: String, systemImage: String?, color: Color, showSpinner: Bool) -> some View {
        HStack(spacing: 6) {
            if showSpinner {
                ProgressView().tint(.white)
            } else {
                if let systemImage {
                    Image(systemName: systemImage)
                        .font(.system(size: 14))
                }
                Text(title)
                    .font(.system(size: 15, weight: .semibold))
            }
        }
        .foregroundColor(.white)
        .frame(maxWidth: .infinity)
        .frame(height: 50)
        .background(color)
        .cornerRadius(12)
    }

    // MARK: - Logic

    private func loadPickedPhotos(_ items: [PhotosPickerItem]) async {
        var loaded: [UIImage] = []
        for item in items {
            if let data = try? await item.loadTransferable(type: Data.self),
               let img = UIImage(data: data) {
                loaded.append(img)
            }
        }
        await MainActor.run {
            for img in loaded where photos.count < kMaxPhotos {
                photos.append(img)
            }
            photoPickerItems = []
        }
    }

    private func loadPickedVideos(_ items: [PhotosPickerItem]) async {
        guard let item = items.first else { return }
        await MainActor.run { isLoadingVideo = true }
        defer { Task { @MainActor in
            isLoadingVideo = false
            videoPickerItems = []
        } }

        guard let data = try? await item.loadTransferable(type: Data.self) else {
            return
        }

        // Лимит 100 МБ
        if data.count > 100 * 1024 * 1024 {
            await MainActor.run {
                Haptics.warning()
            }
            return
        }

        let upload = APIClient.IssueVideoUpload(
            data: data,
            filename: "video_\(Int(Date().timeIntervalSince1970)).mp4",
            mimeType: "video/mp4"
        )
        await MainActor.run {
            videos = [upload]
        }
    }

    private func submit(emergency: Bool) async {
        let trimmed = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            Haptics.warning()
            return
        }

        isSubmitting = true
        isEmergencyPath = emergency
        let prio: IssuePriority = emergency ? .emergency : .normal
        let descText = description.trimmingCharacters(in: .whitespacesAndNewlines)
        let addrText = address.trimmingCharacters(in: .whitespacesAndNewlines)

        let ok = await onSubmit(
            trimmed,
            descText.isEmpty ? nil : descText,
            category,
            prio,
            addrText.isEmpty ? nil : addrText,
            photos,
            videos
        )

        isSubmitting = false
        isEmergencyPath = false

        if ok {
            dismiss()
        }
    }

    private func byteCountString(_ count: Int) -> String {
        let f = ByteCountFormatter()
        f.allowedUnits = [.useMB, .useKB]
        f.countStyle = .file
        return f.string(fromByteCount: Int64(count))
    }
}

// MARK: - Backing card style helper

private struct AppCardBackground: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 12)
            .fill(AppTheme.card)
    }
}
