//
//  NewsFeaturedCardView.swift
//  CoinPilot
//
//  Created by Antigravity on 01/12/2026.
//

import SwiftUI

struct NewsFeaturedCardView: View {
    let article: NewsArticleModel
    let isBookmarked: Bool
    let onTap: () -> Void
    let onBookmarkTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 10) {
                // Hero Visual Header
                ZStack(alignment: .topLeading) {
                    NewsThumbnailView(
                        imageURL: article.imageURL,
                        category: article.category,
                        primarySymbol: article.relatedCoinSymbols.first,
                        cornerRadius: 12,
                        iconSize: 30
                    )
                    .frame(height: 118)
                    .frame(maxWidth: .infinity)
                    
                    // Top Badges Overlay
                    HStack(spacing: 6) {
                        if article.isBreaking {
                            HStack(spacing: 4) {
                                Image(systemName: "bolt.fill")
                                    .font(.system(size: 9, weight: .bold))
                                Text("BREAKING")
                                    .font(.system(size: 9, weight: .black))
                                    .tracking(0.4)
                            }
                            .foregroundStyle(.white)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.orange)
                            .clipShape(Capsule())
                        }
                        
                        Spacer()
                        
                        // Sentiment Pill
                        HStack(spacing: 3) {
                            Image(systemName: article.sentiment.systemImage)
                                .font(.system(size: 9, weight: .bold))
                            Text(article.sentiment.rawValue)
                                .font(.system(size: 10, weight: .bold))
                        }
                        .foregroundStyle(article.sentiment.tintColor)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 4)
                        .background(
                            Capsule()
                                .fill(Color.theme.background.opacity(0.92))
                        )
                        .overlay(
                            Capsule()
                                .stroke(article.sentiment.tintColor.opacity(0.25), lineWidth: 1)
                        )
                    }
                    .padding(10)
                }
                
                // Category & Source Meta
                HStack(spacing: 6) {
                    Text(article.category.rawValue.uppercased())
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundStyle(article.category.accentColor)
                    
                    Text("•")
                        .font(.caption2)
                        .foregroundStyle(Color.theme.secondaryText.opacity(0.6))
                    
                    Text(article.sourceName)
                        .font(.caption2)
                        .fontWeight(.semibold)
                        .foregroundStyle(Color.theme.secondaryText)
                        .lineLimit(1)
                    
                    Spacer()
                    
                    Text(article.relativeTimeString)
                        .font(.caption2)
                        .foregroundStyle(Color.theme.secondaryText)
                }
                
                // Headline
                Text(article.title)
                    .font(.system(size: 15, weight: .bold, design: .rounded))
                    .foregroundStyle(Color.theme.accent)
                    .lineLimit(3)
                    .multilineTextAlignment(.leading)
                    .fixedSize(horizontal: false, vertical: true)
                
                Spacer(minLength: 0)
                
                // Footer: Coin Tags & Bookmark
                HStack(spacing: 6) {
                    ForEach(article.relatedCoinSymbols.prefix(3), id: \.self) { symbol in
                        Text(symbol)
                            .font(.system(size: 10, weight: .bold, design: .monospaced))
                            .foregroundStyle(Color.theme.accent)
                            .padding(.horizontal, 7)
                            .padding(.vertical, 3)
                            .background(Color.theme.secondaryText.opacity(0.1))
                            .clipShape(Capsule())
                    }
                    
                    Spacer()
                    
                    Button(action: onBookmarkTap) {
                        Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                            .font(.system(size: 14, weight: .semibold))
                            .foregroundStyle(isBookmarked ? Color.yellow : Color.theme.secondaryText)
                            .frame(width: 28, height: 28)
                            .background(Color.theme.secondaryText.opacity(0.08))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
            .frame(width: 282, height: 278)
            .background(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .fill(Color.theme.background)
                    .shadow(color: Color.theme.accent.opacity(0.06), radius: 8, x: 0, y: 3)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(Color.theme.secondaryText.opacity(0.12), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    NewsFeaturedCardView(
        article: NewsArticleModel.sampleArticles[0],
        isBookmarked: true,
        onTap: {},
        onBookmarkTap: {}
    )
    .padding()
}
