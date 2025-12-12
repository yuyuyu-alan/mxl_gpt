import SwiftUI

struct CardModel: Identifiable, Equatable {
    let id: Int
    let backSymbol: String
    let frontSymbol: String
}

struct CardFanPicker: View {
    let namespace: Namespace.ID
    let cards: [CardModel]
    @Binding var picked: CardModel?

    // 扇形参数（按视频微调）
    var spreadAngle: Angle = .degrees(78)
    var radius: CGFloat = 260
    var anchorY: CGFloat = 1.10
    var cardSize: CGSize = .init(width: 64, height: 96)

    var hoverLift: CGFloat = 26
    var hoverScale: CGFloat = 1.12

    // “确认抽离”的短暂抽出
    var confirmPreLift: CGFloat = 90
    var confirmPreScale: CGFloat = 1.18

    private enum Phase: Equatable {
        case idle
        case hovering
        case confirming(CardModel.ID)
    }

    @State private var phase: Phase = .idle
    @State private var hoveredID: CardModel.ID? = nil

    private var isLocked: Bool { picked != nil || (phase.isConfirming) }

    var body: some View {
        GeometryReader { geo in
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let anchor = CGPoint(x: geo.size.width / 2, y: geo.size.height * anchorY)

            ZStack {
                ForEach(Array(cards.enumerated()), id: \.element.id) { (i, card) in
                    let angle = angleForIndex(i, total: cards.count)
                    let base = baseTransform(angle: angle, anchor: anchor, center: center)

                    let isHover = hoveredID == card.id
                    let isConfirmingThis = phase.confirmingID == card.id

                    CardBackView(symbol: card.backSymbol)
                        .frame(width: cardSize.width, height: cardSize.height)
                        .matchedGeometryEffect(id: "card-\(card.id)", in: namespace, isSource: picked == nil)
                        .transformEffect(base)
                        .scaleEffect(isConfirmingThis ? confirmPreScale : (isHover ? hoverScale : 1.0))
                        .offset(y: isConfirmingThis ? -confirmPreLift : (isHover ? -hoverLift : 0))
                        .zIndex(zIndex(for: card))
                        .opacity(opacity(for: card))
                        .animation(.spring(response: 0.28, dampingFraction: 0.82), value: hoveredID)
                        .animation(.spring(response: 0.22, dampingFraction: 0.9), value: phase)
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
            .gesture(dragGesture(in: geo.size))
        }
        .allowsHitTesting(!isLocked)
    }

    private func opacity(for card: CardModel) -> Double {
        switch phase {
        case .idle:
            return 1
        case .hovering:
            if let h = hoveredID { return (h == card.id) ? 1 : 0.92 }
            return 1
        case .confirming(let id):
            return (id == card.id) ? 1 : 0.25
        }
    }

    private func zIndex(for card: CardModel) -> Double {
        if phase.confirmingID == card.id { return 100_000 }
        if hoveredID == card.id { return 10_000 }
        return Double(card.id)
    }

    private func dragGesture(in size: CGSize) -> some Gesture {
        DragGesture(minimumDistance: 0, coordinateSpace: .local)
            .onChanged { value in
                guard !isLocked else { return }
                phase = .hovering
                hoveredID = nearestCardID(to: value.location, in: size)
            }
            .onEnded { _ in
                guard !isLocked else { return }
                guard let id = hoveredID,
                      let card = cards.first(where: { $0.id == id })
                else {
                    phase = .idle
                    return
                }

                // 先短暂抽离，再弹层
                phase = .confirming(id)
                let delay = 0.18

                DispatchQueue.main.asyncAfter(deadline: .now() + delay) {
                    withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
                        picked = card
                    }
                    // 保持 confirming，直到弹层消失后（picked=nil）才会允许交互
                }
            }
    }

    // MARK: - Geometry

    private func angleForIndex(_ i: Int, total: Int) -> Angle {
        guard total > 1 else { return .degrees(0) }
        let start = -spreadAngle.radians / 2
        let step = spreadAngle.radians / Double(total - 1)
        return .radians(start + step * Double(i))
    }

    private func baseTransform(angle: Angle, anchor: CGPoint, center: CGPoint) -> CGAffineTransform {
        let a = CGFloat(angle.radians)
        let x = anchor.x + radius * sin(a)
        let y = anchor.y - radius * cos(a)

        var t = CGAffineTransform(translationX: x - center.x, y: y - center.y)
        t = t.rotated(by: a * 0.55)
        return t
    }

    private func nearestCardID(to point: CGPoint, in size: CGSize) -> CardModel.ID? {
        let center = CGPoint(x: size.width / 2, y: size.height / 2)
        let anchor = CGPoint(x: size.width / 2, y: size.height * anchorY)

        var best: (id: CardModel.ID, d: CGFloat)? = nil

        for (i, card) in cards.enumerated() {
            let angle = angleForIndex(i, total: cards.count)
            let a = CGFloat(angle.radians)

            let x = anchor.x + radius * sin(a)
            let y = anchor.y - radius * cos(a)

            let cx = center.x + (x - center.x)
            let cy = center.y + (y - center.y)

            let dx = cx - point.x
            let dy = cy - point.y
            let d = dx*dx + dy*dy

            if best == nil || d < best!.d { best = (card.id, d) }
        }
        return best?.id
    }
}

private struct CardBackView: View {
    let symbol: String
    var body: some View {
        RoundedRectangle(cornerRadius: 12, style: .continuous)
            .fill(.ultraThinMaterial.opacity(0.25))
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(.white.opacity(0.18), lineWidth: 1)
            )
            .overlay(
                Image(systemName: symbol)
                    .font(.system(size: 28, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.85))
            )
            .shadow(radius: 14, y: 8)
    }
}

private extension CardFanPicker.Phase {
    var isConfirming: Bool {
        if case .confirming = self { return true }
        return false
    }
    var confirmingID: Int? {
        if case .confirming(let id) = self { return id }
        return nil
    }
}
