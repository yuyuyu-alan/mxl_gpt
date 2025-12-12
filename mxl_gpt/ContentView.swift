//
//  ContentView.swift
//  mxl_gpt
//
//  Created by 高煜 on 2025/12/12.
//

import SwiftUI

struct ContentView: View {
    @Namespace private var ns

    private let cards: [CardModel] = (1...12).map {
        .init(id: $0, backSymbol: "seal.fill", frontSymbol: "sparkles")
    }

    @State private var picked: CardModel? = nil

    var body: some View {
        ZStack {
            LinearGradient(colors: [.black, .indigo.opacity(0.6)],
                           startPoint: .top, endPoint: .bottom)
            .ignoresSafeArea()

            VStack {
                Spacer()

                Text("Drag to pick a card")
                    .font(.headline)
                    .foregroundStyle(.white.opacity(0.92))
                    .padding(.bottom, 10)

                CardFanPicker(
                    namespace: ns,
                    cards: cards,
                    picked: $picked
                )
                .frame(height: 250)
                .padding(.bottom, 18)
            }

            if let picked {
                PickedCardModal(
                    namespace: ns,
                    card: picked,
                    onClose: {
                        withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) {
                            self.picked = nil
                        }
                    }
                )
                .transition(.opacity.combined(with: .scale(scale: 0.98)))
                .zIndex(10)
            }
        }
    }
}

#Preview {
    ContentView()
}

