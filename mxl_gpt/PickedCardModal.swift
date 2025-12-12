import SwiftUI

struct PickedCardModal: View {
    let namespace: Namespace.ID
    let card: CardModel
    let onClose: () -> Void

    @State private var isFlipped: Bool = false
    @State private var dragY: CGFloat = 0

    var body: some View {
        ZStack {
            Color.black.opacity(0.55)
                .ignoresSafeArea()
                .onTapGesture { onClose() }

            VStack(spacing: 14) {
                FlipBookCard(
                    isFlipped: $isFlipped,
                    perspective: 0.98,
                    duration: 0.62,
                    front: { CardFrontView(symbol: card.frontSymbol) },
                    back: { CardBackFace(symbol: card.backSymbol) }
                )
                .frame(width: 240, height: 340)
                .matchedGeometryEffect(id: "card-\(card.id)", in: namespace, isSource: false)
                .onTapGesture {
                    withAnimation(.spring(response: 0.55, dampingFraction: 0.88)) {
                        isFlipped.toggle()
                    }
                }

                HStack(spacing: 12) {
                    Button {
                        withAnimation(.spring(response: 0.55, dampingFraction: 0.88)) {
                            isFlipped.toggle()
                        }
                    } label: {
                        Text(isFlipped ? "Flip Back" : "Flip")
                            .font(.headline)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(.white.opacity(0.14), in: Capsule())
                    }

                    Button { onClose() } label: {
                        Text("Close")
                            .font(.headline)
                            .padding(.horizontal, 16)
                            .padding(.vertical, 10)
                            .background(.white.opacity(0.14), in: Capsule())
                    }
                }
                .foregroundStyle(.white.opacity(0.92))
                .padding(.top, 6)
            }
            .padding(.top, 10)
            .offset(y: dragY)
            .scaleEffect(1 - min(max(dragY, 0), 200) / 1800)
            .gesture(dragToDismiss)
        }
    }

    private var dragToDismiss: some Gesture {
        DragGesture()
            .onChanged { v in
                dragY = max(0, v.translation.height)
            }
            .onEnded { v in
                let shouldClose = dragY > 120 || v.velocity.height > 900
                if shouldClose {
                    onClose()
                } else {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.86)) {
                        dragY = 0
                    }
                }
            }
    }
}

private struct CardFrontView: View {
    let symbol: String
    var body: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(.thinMaterial.opacity(0.32))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(.white.opacity(0.18), lineWidth: 1)
            )
            .overlay(
                VStack(spacing: 10) {
                    Image(systemName: symbol)
                        .font(.system(size: 42, weight: .semibold))
                    Text("Your Card")
                        .font(.title3.weight(.semibold))
                }
                .foregroundStyle(.white.opacity(0.92))
            )
            .shadow(radius: 26, y: 14)
    }
}

private struct CardBackFace: View {
    let symbol: String
    var body: some View {
        RoundedRectangle(cornerRadius: 18, style: .continuous)
            .fill(.ultraThinMaterial.opacity(0.25))
            .overlay(
                RoundedRectangle(cornerRadius: 18, style: .continuous)
                    .stroke(.white.opacity(0.18), lineWidth: 1)
            )
            .overlay(
                Image(systemName: symbol)
                    .font(.system(size: 34, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
            )
            .shadow(radius: 26, y: 14)
    }
}

/// 更像“书页”的翻转：
/// - 3D rotation + opacity 切面（避免叠影）
/// - 加入动态高光/暗边（翻到 90°最明显）
struct FlipBookCard<Front: View, Back: View>: View {
    @Binding var isFlipped: Bool
    var perspective: CGFloat = 0.98
    var duration: Double = 0.62

    @ViewBuilder var front: () -> Front
    @ViewBuilder var back: () -> Back

    @State private var progress: CGFloat = 0 // 0..1

    var body: some View {
        ZStack {
            back()
                .overlay(bookEdgeShade(progress: progress))
                .opacity(isFlipped ? 0 : 1)
                .rotation3DEffect(.degrees(isFlipped ? 180 : 0),
                                  axis: (x: 0, y: 1, z: 0),
                                  perspective: perspective)

            front()
                .overlay(bookEdgeShade(progress: 1 - progress))
                .opacity(isFlipped ? 1 : 0)
                .rotation3DEffect(.degrees(isFlipped ? 0 : -180),
                                  axis: (x: 0, y: 1, z: 0),
                                  perspective: perspective)
        }
        .onChange(of: isFlipped) { _, newValue in
            withAnimation(.easeInOut(duration: duration)) {
                progress = newValue ? 1 : 0
            }
        }
        .animation(.easeInOut(duration: duration), value: isFlipped)
    }

    private func bookEdgeShade(progress: CGFloat) -> some View {
        // progress 0/1：平面；0.5：侧边最窄 => 高光更强
        let mid = abs(progress - 0.5) * 2 // 0 at mid, 1 at edges
        let highlight = 0.22 * (1 - mid)
        let shadow = 0.20 * (1 - mid)

        return Rectangle()
            .fill(
                LinearGradient(
                    colors: [
                        Color.black.opacity(shadow),
                        Color.white.opacity(highlight),
                        Color.black.opacity(shadow)
                    ],
                    startPoint: .leading,
                    endPoint: .trailing
                )
            )
            .blendMode(.overlay)
            .allowsHitTesting(false)
    }
}

private extension DragGesture.Value {
    var velocity: CGSize {
        // SwiftUI 没直接暴露速度；用 predictedEndLocation 近似
        let dx = predictedEndLocation.x - location.x
        let dy = predictedEndLocation.y - location.y
        return CGSize(width: dx * 60, height: dy * 60) // 粗略转换为 px/s 量级
    }
}
