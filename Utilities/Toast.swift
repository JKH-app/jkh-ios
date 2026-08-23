import SwiftUI

enum ToastStyle {
    case info, success, warning, error

    var tint: Color {
        switch self {
        case .info:    return Color(red: 0.18, green: 0.35, blue: 0.85)
        case .success: return .green
        case .warning: return .orange
        case .error:   return .red
        }
    }

    var icon: String {
        switch self {
        case .info:    return "info.circle.fill"
        case .success: return "checkmark.circle.fill"
        case .warning: return "exclamationmark.triangle.fill"
        case .error:   return "xmark.octagon.fill"
        }
    }
}

struct Toast: Equatable {
    let id: UUID
    let message: String
    let style: ToastStyle

    init(_ message: String, style: ToastStyle = .info) {
        self.id = UUID()
        self.message = message
        self.style = style
    }

    static func == (lhs: Toast, rhs: Toast) -> Bool { lhs.id == rhs.id }
}

private struct ToastView: View {
    let toast: Toast

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: toast.style.icon)
                .foregroundColor(toast.style.tint)
                .font(.system(size: 18))
            Text(toast.message)
                .font(.subheadline)
                .foregroundColor(.primary)
                .lineLimit(3)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 12)
        .background(
            RoundedRectangle(cornerRadius: 14)
                .fill(Color(.systemBackground))
                .shadow(color: .black.opacity(0.12), radius: 10, x: 0, y: 4)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 14)
                .stroke(Color.gray.opacity(0.12), lineWidth: 1)
        )
        .padding(.horizontal, 16)
    }
}

private struct ToastModifier: ViewModifier {
    @Binding var toast: Toast?
    var duration: Double

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let current = toast {
                    ToastView(toast: current)
                        .transition(.move(edge: .top).combined(with: .opacity))
                        .padding(.top, 12)
                        .onAppear {
                            let id = current.id
                            DispatchQueue.main.asyncAfter(deadline: .now() + duration) {
                                if toast?.id == id {
                                    withAnimation(.easeOut(duration: 0.25)) { toast = nil }
                                }
                            }
                        }
                }
            }
            .animation(.spring(response: 0.35, dampingFraction: 0.85), value: toast)
    }
}

extension View {
    func toast(_ binding: Binding<Toast?>, duration: Double = 2.5) -> some View {
        modifier(ToastModifier(toast: binding, duration: duration))
    }
}
