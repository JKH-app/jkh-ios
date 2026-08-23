import SwiftUI

private struct ShimmerModifier: ViewModifier {
    @State private var phase: CGFloat = -1

    func body(content: Content) -> some View {
        content
            .overlay(
                GeometryReader { geo in
                    LinearGradient(
                        colors: [
                            Color.white.opacity(0),
                            Color.white.opacity(0.45),
                            Color.white.opacity(0)
                        ],
                        startPoint: .leading,
                        endPoint: .trailing
                    )
                    .frame(width: geo.size.width * 0.6)
                    .offset(x: geo.size.width * phase)
                    .blendMode(.plusLighter)
                }
            )
            .mask(content)
            .onAppear {
                withAnimation(.linear(duration: 1.1).repeatForever(autoreverses: false)) {
                    phase = 1.4
                }
            }
    }
}

extension View {
    func shimmer() -> some View { modifier(ShimmerModifier()) }
}

struct SkeletonRow: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 8) {
                RoundedRectangle(cornerRadius: 6).frame(width: 64, height: 16)
                Spacer()
                RoundedRectangle(cornerRadius: 6).frame(width: 48, height: 16)
            }
            RoundedRectangle(cornerRadius: 6).frame(height: 18)
            RoundedRectangle(cornerRadius: 6).frame(width: 180, height: 12)
        }
        .foregroundColor(Color(.systemGray5))
        .padding(14)
        .background(
            RoundedRectangle(cornerRadius: 14).fill(Color(.secondarySystemBackground))
        )
        .shimmer()
    }
}

struct SkeletonList: View {
    let count: Int
    init(count: Int = 5) { self.count = count }

    var body: some View {
        VStack(spacing: 10) {
            ForEach(0..<count, id: \.self) { _ in
                SkeletonRow()
            }
        }
        .padding(.horizontal, 16)
        .padding(.top, 8)
    }
}
