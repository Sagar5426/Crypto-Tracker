//
//  NewsThumbnailView.swift
//  CoinPilot
//
//  Created by Antigravity on 01/12/2026.
//

import SwiftUI

struct NewsThumbnailView: View {
    let imageURL: String?
    let category: NewsCategory
    let primarySymbol: String?
    var cornerRadius: CGFloat = 12
    var iconSize: CGFloat = 24
    
    var body: some View {
        Color.clear
            .overlay {
                if let imageURL, let url = URL(string: imageURL) {
                    AsyncImage(url: url) { phase in
                        switch phase {
                        case .success(let image):
                            image
                                .resizable()
                                .scaledToFill()
                        case .failure, .empty:
                            fallbackArtwork
                        @unknown default:
                            fallbackArtwork
                        }
                    }
                } else {
                    fallbackArtwork
                }
            }
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
    }
    
    private var fallbackArtwork: some View {
        ZStack {
            LinearGradient(
                colors: [
                    category.accentColor.opacity(0.26),
                    category.accentColor.opacity(0.08),
                    Color.theme.accent.opacity(0.06)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
            
            // Subtle decorative ring
            Circle()
                .stroke(category.accentColor.opacity(0.18), lineWidth: 1)
                .scaleEffect(1.35)
                .offset(x: 18, y: -18)
            
            VStack(spacing: 4) {
                Image(systemName: category.systemImage)
                    .font(.system(size: iconSize, weight: .semibold))
                    .foregroundStyle(category.accentColor)
                
                if let symbol = primarySymbol, !symbol.isEmpty {
                    Text(symbol.uppercased())
                        .font(.system(size: max(9, iconSize * 0.42), weight: .heavy, design: .rounded))
                        .foregroundStyle(category.accentColor.opacity(0.85))
                        .tracking(0.6)
                }
            }
        }
    }
}

#Preview {
    HStack(spacing: 16) {
        NewsThumbnailView(imageURL: nil, category: .bitcoin, primarySymbol: "BTC")
            .frame(width: 84, height: 84)
        NewsThumbnailView(imageURL: nil, category: .defi, primarySymbol: "SOL")
            .frame(width: 84, height: 84)
    }
    .padding()
}
