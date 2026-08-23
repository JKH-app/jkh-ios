import SwiftUI
import SafariServices
import QuickLook

struct ChatView: View {
    @StateObject private var chatViewModel = ChatViewModel()
    @EnvironmentObject private var session: SessionViewModel
    @FocusState private var isInputFocused: Bool

    var body: some View {
        NavigationStack {
            ZStack {
                AppTheme.bg.ignoresSafeArea()

                VStack(spacing: 0) {
                    chatHeader

                    messagesArea

                    if let errorMessage = chatViewModel.errorMessage {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.circle.fill")
                                .font(.system(size: 12))
                            Text(errorMessage)
                                .font(.system(size: 12))
                        }
                        .foregroundColor(AppTheme.danger)
                        .padding(.horizontal, 20)
                        .padding(.vertical, 8)
                    }

                    inputArea
                }
            }
            .navigationBarHidden(true)
            .task {
                chatViewModel.attach(session: session)
            }
        }
    }

    // MARK: - Header

    private var chatHeader: some View {
        HStack(spacing: 12) {
            ZStack {
                RoundedRectangle(cornerRadius: AppTheme.radiusS)
                    .fill(Color.white.opacity(0.15))
                    .frame(width: 40, height: 40)
                Image(systemName: "scale.3d")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(.white)
            }

            VStack(alignment: .leading, spacing: 2) {
                Text("Юридический консультант")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                HStack(spacing: 5) {
                    Circle().fill(AppTheme.success).frame(width: 5, height: 5)
                    Text("Жилищное право РК")
                        .font(.system(size: 11))
                        .foregroundColor(.white.opacity(0.75))
                }
            }

            Spacer()

            Menu {
                Button(role: .destructive) {
                    chatViewModel.clearHistory()
                } label: {
                    Label("Очистить историю", systemImage: "trash")
                }
            } label: {
                Image(systemName: "ellipsis")
                    .font(.system(size: 16, weight: .semibold))
                    .foregroundColor(.white)
                    .frame(width: 32, height: 32)
                    .background(Color.white.opacity(0.12))
                    .clipShape(Circle())
            }
        }
        .padding(.horizontal, 20)
        .padding(.vertical, 14)
        .background(AppTheme.heroGradient)
        .contentShape(Rectangle())
        .onTapGesture { isInputFocused = false }
    }

    // MARK: - Messages

    private var messagesArea: some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 12) {
                    if chatViewModel.messages.isEmpty {
                        welcomeBlock
                    } else {
                        ForEach(chatViewModel.messages) { message in
                            ChatMessageBubble(message: message)
                                .id(message.id)
                        }

                        if chatViewModel.isLoading {
                            typingIndicator
                                .id("loading")
                        }
                    }
                }
                .padding(.vertical, 16)
            }
            .scrollIndicators(.hidden)
            .contentShape(Rectangle())
            .onTapGesture { isInputFocused = false }
            .onChange(of: chatViewModel.messages.count) { _ in
                if let last = chatViewModel.messages.last {
                    withAnimation { proxy.scrollTo(last.id, anchor: .bottom) }
                }
            }
            .onChange(of: chatViewModel.isLoading) { _ in
                if chatViewModel.isLoading {
                    withAnimation { proxy.scrollTo("loading", anchor: .bottom) }
                }
            }
        }
    }

    private var welcomeBlock: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(AppTheme.accent.opacity(0.08))
                    .frame(width: 88, height: 88)
                Image(systemName: "scale.3d")
                    .font(.system(size: 34, weight: .light))
                    .foregroundColor(AppTheme.accent)
            }
            VStack(spacing: 6) {
                Text("Здравствуйте")
                    .font(.system(size: 18, weight: .semibold))
                    .foregroundColor(AppTheme.textPrimary)
                Text("Я отвечу на вопросы о жилищном законодательстве Казахстана. Задайте вопрос ниже.")
                    .font(.system(size: 13))
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 36)
            }

            VStack(spacing: 8) {
                ForEach([
                    "Что входит в обязанности КСК?",
                    "Как организовать общее собрание?",
                    "Какие документы нужны для перепланировки?"
                ], id: \.self) { suggestion in
                    Button {
                        Haptics.light()
                        chatViewModel.inputText = suggestion
                        isInputFocused = true
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: "sparkles")
                                .font(.system(size: 11))
                            Text(suggestion)
                                .font(.system(size: 13))
                            Spacer()
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 11, weight: .semibold))
                        }
                        .foregroundColor(AppTheme.accent)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 11)
                        .background(AppTheme.card)
                        .cornerRadius(AppTheme.radiusM)
                        .overlay(
                            RoundedRectangle(cornerRadius: AppTheme.radiusM)
                                .stroke(AppTheme.cardBorder.opacity(0.5), lineWidth: 0.5)
                        )
                    }
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 8)
        }
        .padding(.top, 48)
    }

    private var typingIndicator: some View {
        HStack(spacing: 8) {
            ForEach(0..<3) { i in
                Circle()
                    .fill(AppTheme.textSecondary.opacity(0.6))
                    .frame(width: 7, height: 7)
                    .scaleEffect(chatViewModel.isLoading ? 1.0 : 0.5)
                    .animation(
                        .easeInOut(duration: 0.6)
                            .repeatForever()
                            .delay(Double(i) * 0.2),
                        value: chatViewModel.isLoading
                    )
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .background(AppTheme.card)
        .cornerRadius(AppTheme.radiusM)
        .overlay(
            RoundedRectangle(cornerRadius: AppTheme.radiusM)
                .stroke(AppTheme.cardBorder.opacity(0.5), lineWidth: 0.5)
        )
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.horizontal, 20)
    }

    // MARK: - Input

    private var inputArea: some View {
        HStack(spacing: 10) {
            TextField("", text: $chatViewModel.inputText, prompt: Text("Задайте вопрос…").foregroundColor(AppTheme.textTertiary), axis: .vertical)
                .font(.system(size: 14))
                .foregroundColor(AppTheme.textPrimary)
                .tint(AppTheme.accent)
                .padding(.horizontal, 14)
                .padding(.vertical, 12)
                .background(AppTheme.card)
                .cornerRadius(AppTheme.radiusL)
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.radiusL)
                        .stroke(AppTheme.cardBorder.opacity(0.5), lineWidth: 0.5)
                )
                .lineLimit(1...5)
                .focused($isInputFocused)
                .onSubmit {
                    Task { await chatViewModel.sendMessage() }
                }

            Button {
                Task { await chatViewModel.sendMessage() }
            } label: {
                let disabled = chatViewModel.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || chatViewModel.isLoading
                ZStack {
                    Circle()
                        .fill(disabled ? AppTheme.cardMuted : AppTheme.accent)
                    Image(systemName: "arrow.up")
                        .font(.system(size: 16, weight: .bold))
                        .foregroundColor(disabled ? AppTheme.textTertiary : .white)
                }
                .frame(width: 42, height: 42)
            }
            .disabled(chatViewModel.inputText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || chatViewModel.isLoading)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
        .background(
            AppTheme.bg
                .overlay(
                    Rectangle()
                        .frame(height: 0.5)
                        .foregroundColor(AppTheme.cardBorder.opacity(0.5)),
                    alignment: .top
                )
        )
    }
}

// MARK: - Message bubble

struct ChatMessageBubble: View {
    let message: ChatMessage

    var isUser: Bool { message.role == "user" }

    var body: some View {
        HStack(alignment: .top, spacing: 8) {
            if isUser { Spacer(minLength: 48) }

            VStack(alignment: isUser ? .trailing : .leading, spacing: 6) {
                Text(message.content)
                    .font(.system(size: 14))
                    .foregroundColor(isUser ? .white : AppTheme.textPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 10)
                    .background(
                        Group {
                            if isUser {
                                AnyView(AppTheme.accentGradient)
                            } else {
                                AnyView(AppTheme.card)
                            }
                        }
                    )
                    .cornerRadius(AppTheme.radiusM)
                    .overlay(
                        isUser ? nil :
                        RoundedRectangle(cornerRadius: AppTheme.radiusM)
                            .stroke(AppTheme.cardBorder.opacity(0.5), lineWidth: 0.5)
                    )

                if !isUser, let sources = message.sources, !sources.isEmpty {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("ИСТОЧНИКИ")
                            .font(.system(size: 9, weight: .bold))
                            .foregroundColor(AppTheme.textSecondary)
                            .tracking(0.8)
                        ForEach(Array(sources.enumerated()), id: \.offset) { index, source in
                            SourceItemView(source: source, index: index)
                        }
                    }
                    .padding(.leading, 4)
                }

                Text(formatTime(message.timestamp))
                    .font(.system(size: 10))
                    .foregroundColor(AppTheme.textTertiary)
                    .padding(.horizontal, 4)
            }

            if !isUser { Spacer(minLength: 48) }
        }
        .padding(.horizontal, 16)
    }

    private func formatTime(_ date: Date) -> String {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "ru_RU")
        formatter.timeStyle = .short
        return formatter.string(from: date)
    }

    private func formatTime(_ timestamp: TimeInterval) -> String {
        formatTime(Date(timeIntervalSince1970: timestamp))
    }
}

// MARK: - Source item

struct SourceItemView: View {
    let source: ChatSource
    let index: Int
    @State private var showSafariView = false
    @State private var showDocumentView = false
    @State private var isDownloading = false
    @State private var downloadError: String?
    @State private var showErrorAlert = false
    @State private var showShareSheet = false
    @State private var fileToShare: URL?
    @State private var downloadedFileURL: URL?

    var body: some View {
        if let urlString = source.url, let url = URL(string: urlString) {
            Button {
                Task { await downloadAndOpenDocument(url: url, forReading: true) }
            } label: {
                HStack(spacing: 6) {
                    Image(systemName: "doc.text.fill")
                        .font(.system(size: 10))
                    Text(source.title ?? "Источник \(index + 1)")
                        .font(.system(size: 11, weight: .medium))
                        .lineLimit(1)
                    if isDownloading {
                        ProgressView().scaleEffect(0.6).tint(AppTheme.accent)
                    } else {
                        Image(systemName: "arrow.up.right")
                            .font(.system(size: 9, weight: .bold))
                    }
                }
                .foregroundColor(AppTheme.accent)
                .padding(.horizontal, 9)
                .padding(.vertical, 5)
                .background(AppTheme.accent.opacity(0.08))
                .cornerRadius(AppTheme.radiusS)
                .overlay(
                    RoundedRectangle(cornerRadius: AppTheme.radiusS)
                        .stroke(AppTheme.accent.opacity(0.2), lineWidth: 0.5)
                )
            }
            .contextMenu {
                Button {
                    Task { await downloadAndOpenDocument(url: url, forReading: true) }
                } label: {
                    Label("Прочитать", systemImage: "book.fill")
                }
                Button {
                    UIApplication.shared.open(url)
                } label: {
                    Label("Открыть в Safari", systemImage: "safari")
                }
                Button {
                    Task { await downloadDocument(url: url) }
                } label: {
                    Label("Скачать", systemImage: "arrow.down.circle.fill")
                }
            }
            .sheet(isPresented: $showSafariView) {
                SafariView(url: url)
            }
            .sheet(isPresented: $showDocumentView) {
                if let fileURL = downloadedFileURL {
                    DocumentPreviewView(fileURL: fileURL)
                }
            }
            .sheet(isPresented: $showShareSheet) {
                if let fileURL = fileToShare {
                    ShareSheet(activityItems: [fileURL])
                }
            }
            .alert("Ошибка", isPresented: $showErrorAlert) {
                Button("OK") { downloadError = nil }
            } message: {
                if let error = downloadError { Text(error) }
            }
        } else if let title = source.title {
            HStack(spacing: 6) {
                Image(systemName: "doc.text")
                    .font(.system(size: 10))
                Text(title)
                    .font(.system(size: 11))
                    .lineLimit(1)
            }
            .foregroundColor(AppTheme.textSecondary)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(AppTheme.cardMuted)
            .cornerRadius(AppTheme.radiusS)
        }
    }

    private func downloadAndOpenDocument(url: URL, forReading: Bool) async {
        isDownloading = true
        downloadError = nil

        do {
            let (data, response) = try await URLSession.shared.data(from: url)

            guard let httpResponse = response as? HTTPURLResponse,
                  (200...299).contains(httpResponse.statusCode) else {
                await MainActor.run {
                    downloadError = "Не удалось загрузить документ"
                    showErrorAlert = true
                    isDownloading = false
                }
                return
            }

            var fileName = url.lastPathComponent
            if fileName.isEmpty || !fileName.contains(".") {
                if let contentDisposition = httpResponse.value(forHTTPHeaderField: "Content-Disposition"),
                   let filenameRange = contentDisposition.range(of: "filename=") {
                    let filename = String(contentDisposition[filenameRange.upperBound...])
                        .trimmingCharacters(in: CharacterSet(charactersIn: "\"'"))
                    if !filename.isEmpty {
                        fileName = filename
                    }
                }
                if fileName.isEmpty || !fileName.contains(".") {
                    let contentType = httpResponse.value(forHTTPHeaderField: "Content-Type") ?? ""
                    if contentType.contains("pdf") {
                        fileName = "document_\(Date().timeIntervalSince1970).pdf"
                    } else if contentType.contains("word") || contentType.contains("document") {
                        fileName = "document_\(Date().timeIntervalSince1970).docx"
                    } else {
                        fileName = "document_\(Date().timeIntervalSince1970).txt"
                    }
                }
            }

            let tempPath = FileManager.default.temporaryDirectory
            let fileURL = tempPath.appendingPathComponent(fileName)
            try data.write(to: fileURL)

            await MainActor.run {
                if forReading {
                    downloadedFileURL = fileURL
                    showDocumentView = true
                } else {
                    fileToShare = fileURL
                    showShareSheet = true
                }
                isDownloading = false
            }
        } catch {
            await MainActor.run {
                downloadError = "Ошибка при загрузке: \(error.localizedDescription)"
                showErrorAlert = true
                isDownloading = false
            }
        }
    }

    private func downloadDocument(url: URL) async {
        await downloadAndOpenDocument(url: url, forReading: false)
    }
}

// MARK: - UIKit wrappers (без изменений)

struct SafariView: UIViewControllerRepresentable {
    let url: URL
    func makeUIViewController(context: Context) -> SFSafariViewController {
        SFSafariViewController(url: url)
    }
    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}

struct ShareSheet: UIViewControllerRepresentable {
    let activityItems: [Any]
    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: activityItems, applicationActivities: nil)
    }
    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

struct DocumentPreviewView: UIViewControllerRepresentable {
    let fileURL: URL
    func makeUIViewController(context: Context) -> QLPreviewController {
        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return controller
    }
    func updateUIViewController(_ uiViewController: QLPreviewController, context: Context) {}
    func makeCoordinator() -> Coordinator { Coordinator(fileURL: fileURL) }

    class Coordinator: NSObject, QLPreviewControllerDataSource {
        let fileURL: URL
        init(fileURL: URL) { self.fileURL = fileURL }
        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }
        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem {
            fileURL as QLPreviewItem
        }
    }
}

#Preview {
    ChatView()
        .environmentObject(SessionViewModel())
}
