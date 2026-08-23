import SwiftUI
import PDFKit

struct ReportsView: View {
    @StateObject private var viewModel = ReportsViewModel()
    @EnvironmentObject private var session: SessionViewModel
    @State private var appeared = false

    var body: some View {
        ZStack {
            AppTheme.bg.ignoresSafeArea()

            VStack(spacing: 0) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text("Отчёты")
                            .font(.system(size: 22, weight: .bold))
                            .foregroundColor(AppTheme.textPrimary)
                        Text("\(viewModel.reports.count) документов")
                            .font(.system(size: 12))
                            .foregroundColor(AppTheme.textSecondary)
                    }
                    Spacer()
                }
                .padding(.horizontal, 20)
                .padding(.top, 12)
                .padding(.bottom, 14)

                content
            }
        }
        .navigationBarTitleDisplayMode(.inline)
        .task {
            viewModel.attach(session: session)
            await viewModel.loadReports()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.85)) {
                appeared = true
            }
        }
    }

    @ViewBuilder
    private var content: some View {
        if viewModel.isLoading && viewModel.reports.isEmpty {
            ScrollView { SkeletonList(count: 5) }
        } else if let errorMessage = viewModel.errorMessage {
            VStack(spacing: 14) {
                ZStack {
                    Circle().fill(AppTheme.danger.opacity(0.10))
                        .frame(width: 88, height: 88)
                    Image(systemName: "exclamationmark.triangle")
                        .font(.system(size: 30))
                        .foregroundColor(AppTheme.danger)
                }
                Text(errorMessage)
                    .font(.system(size: 13))
                    .foregroundColor(AppTheme.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 32)
                AppButton(title: "Повторить", style: .secondary) {
                    Task { await viewModel.refresh() }
                }
                .frame(maxWidth: 180)
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        } else if viewModel.reports.isEmpty {
            EmptyStateView(
                icon: "doc.text",
                title: "Нет отчётов",
                subtitle: "Финансовые отчёты появятся здесь"
            )
        } else {
            ScrollView {
                LazyVStack(spacing: 10) {
                    ForEach(Array(viewModel.reports.enumerated()), id: \.element.id) { index, report in
                        ReportRowView(report: report, session: session)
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
            .refreshable { await viewModel.refresh() }
        }
    }
}

struct ReportRowView: View {
    let report: ReportItem
    let session: SessionViewModel
    @State private var showingDocumentViewer = false
    @State private var documentData: Data?
    @State private var isLoadingFile = false
    @State private var errorLoadingFile: String?

    var body: some View {
        AppCard(padding: 14) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 12) {
                    AccentIconBubble(systemName: "doc.text.fill", size: 40, iconSize: 16)

                    VStack(alignment: .leading, spacing: 4) {
                        Text(report.title)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(AppTheme.textPrimary)
                            .multilineTextAlignment(.leading)
                            .lineLimit(2)

                        if !report.description.isEmpty {
                            Text(report.description)
                                .font(.system(size: 12))
                                .foregroundColor(AppTheme.textSecondary)
                                .multilineTextAlignment(.leading)
                                .lineLimit(2)
                        }
                    }
                    Spacer(minLength: 0)
                }

                if report.has_file, let filename = report.filename {
                    Button {
                        Haptics.light()
                        Task { await loadReportFile() }
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: isLoadingFile ? "arrow.triangle.2.circlepath" : "arrow.down.circle.fill")
                                .font(.system(size: 13))
                            Text(filename)
                                .font(.system(size: 12, weight: .medium))
                                .lineLimit(1)
                            Spacer()
                            if isLoadingFile {
                                ProgressView().scaleEffect(0.7).tint(AppTheme.accent)
                            } else {
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 10, weight: .bold))
                            }
                        }
                        .foregroundColor(AppTheme.accent)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 10)
                        .background(AppTheme.accent.opacity(0.08))
                        .cornerRadius(AppTheme.radiusS)
                        .overlay(
                            RoundedRectangle(cornerRadius: AppTheme.radiusS)
                                .stroke(AppTheme.accent.opacity(0.2), lineWidth: 0.5)
                        )
                    }
                    .disabled(isLoadingFile)

                    if let error = errorLoadingFile {
                        Text(error)
                            .font(.system(size: 11))
                            .foregroundColor(AppTheme.danger)
                    }
                }

                Divider().background(AppTheme.divider)

                HStack(spacing: 8) {
                    if let author = report.author {
                        HStack(spacing: 6) {
                            InitialsAvatar(name: author.name, size: 20)
                            Text(author.name)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundColor(AppTheme.textSecondary)
                                .lineLimit(1)
                        }
                    }
                    Spacer()
                    if let created_at = report.created_at {
                        HStack(spacing: 4) {
                            Image(systemName: "calendar")
                                .font(.system(size: 9))
                            Text(formatDate(created_at))
                                .font(.system(size: 11))
                        }
                        .foregroundColor(AppTheme.textSecondary)
                    }
                }
            }
        }
        .sheet(isPresented: $showingDocumentViewer) {
            if let documentData = documentData, let mimeType = report.mime_type {
                DocumentViewer(data: documentData, mimeType: mimeType, filename: report.filename ?? "report.pdf")
            }
        }
    }

    private func loadReportFile() async {
        guard let accessToken = session.accessToken else {
            errorLoadingFile = "Сессия недоступна"
            return
        }

        isLoadingFile = true
        errorLoadingFile = nil

        do {
            let data = try await APIClient.shared.getReportFile(accessToken: accessToken, reportId: report.id)
            documentData = data
            showingDocumentViewer = true
        } catch {
            errorLoadingFile = (error as? LocalizedError)?.errorDescription ?? "Ошибка загрузки файла"
        }

        isLoadingFile = false
    }

    private func formatDate(_ timestamp: Int) -> String {
        let date = Date(timeIntervalSince1970: TimeInterval(timestamp))
        let formatter = DateFormatter()
        formatter.dateStyle = .short
        formatter.timeStyle = .short
        formatter.locale = Locale(identifier: "ru_RU")
        return formatter.string(from: date)
    }
}

struct DocumentViewer: View {
    let data: Data
    let mimeType: String
    let filename: String
    @Environment(\.dismiss) var dismiss

    var body: some View {
        NavigationStack {
            Group {
                if mimeType.contains("pdf") {
                    PDFViewerView(data: data)
                } else if mimeType.contains("image"), let uiImage = UIImage(data: data) {
                    Image(uiImage: uiImage)
                        .resizable()
                        .scaledToFit()
                } else {
                    VStack(spacing: 14) {
                        ZStack {
                            Circle().fill(AppTheme.accent.opacity(0.10))
                                .frame(width: 88, height: 88)
                            Image(systemName: "doc.fill")
                                .font(.system(size: 36))
                                .foregroundColor(AppTheme.accent)
                        }
                        Text(filename)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundColor(AppTheme.textPrimary)
                        Text("Используйте кнопку «Поделиться», чтобы открыть во внешнем приложении")
                            .font(.system(size: 13))
                            .foregroundColor(AppTheme.textSecondary)
                            .multilineTextAlignment(.center)
                            .padding(.horizontal, 32)
                        ShareLink(item: data, preview: SharePreview(filename)) {
                            Label("Поделиться", systemImage: "square.and.arrow.up")
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundColor(.white)
                                .padding(.horizontal, 20)
                                .padding(.vertical, 12)
                                .background(AppTheme.accentGradient)
                                .cornerRadius(AppTheme.radiusM)
                        }
                    }
                    .padding()
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(AppTheme.bg)
            .navigationTitle(filename)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Готово") { dismiss() }
                        .foregroundColor(AppTheme.accent)
                }
            }
        }
    }
}

struct PDFViewerView: UIViewRepresentable {
    let data: Data

    func makeUIView(context: Context) -> PDFView {
        let pdfView = PDFView()
        pdfView.autoScales = true
        pdfView.displayMode = .singlePageContinuous
        pdfView.displayDirection = .vertical
        if let document = PDFDocument(data: data) {
            pdfView.document = document
        }
        return pdfView
    }

    func updateUIView(_ pdfView: PDFView, context: Context) {}
}

#Preview {
    NavigationStack {
        ReportsView()
            .environmentObject(SessionViewModel())
    }
}
