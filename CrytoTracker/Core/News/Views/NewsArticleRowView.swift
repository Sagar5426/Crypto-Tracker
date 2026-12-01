//
//  NewsArticleRowView.swift
//  CoinPilot
//
//  Created by Antigravity on 01/12/2026.
//

import SwiftUI

struct NewsArticleRowView: View {
    let article: NewsArticleModel
    let isBookmarked: Bool
    let onTap: () -> Void
    let onBookmarkTap: () -> Void
    
    var body: some View {
        Button(action: onTap) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 12) {
                    // Left Content Column
                    VStack(alignment: .leading, spacing: 6) {
                        // Category + Sentiment + Breaking
                        HStack(spacing: 6) {
                            if article.isBreaking {
                                Text("BREAKING")
                                    .font(.system(size: 9, weight: .black))
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 6)
                                    .padding(.vertical, 2)
                                    .background(Color.orange)
                                    .clipShape(Capsule())
                            }
                            
                            Text(article.category.rawValue)
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(article.category.accentColor)
                            
                            Spacer(minLength: 4)
                            
                            HStack(spacing: 3) {
                                Image(systemName: article.sentiment.systemImage)
                                    .font(.system(size: 8, weight: .bold))
                                Text(article.sentiment.rawValue)
                                    .font(.system(size: 10, weight: .bold))
                            }
                            .foregroundStyle(article.sentiment.tintColor)
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2.5)
                            .background(article.sentiment.tintColor.opacity(0.12))
                            .clipShape(Capsule())
                        }
                        
                        // Headline
                        Text(article.title)
                            .font(.system(size: 15, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.theme.accent)
                            .lineLimit(3)
                            .multilineTextAlignment(.leading)
                        
                        // Summary Snippet
                        Text(article.summary)
                            .font(.caption)
                            .foregroundStyle(Color.theme.secondaryText)
                            .lineLimit(2)
                            .multilineTextAlignment(.leading)
                        
                        // Cross-Market Impact Hint (e.g., NVIDIA crash / Election / Fed)
                        if article.category.isCrossMarket, let impact = article.marketImpactSummary {
                            HStack(spacing: 4) {
                                Image(systemName: "bolt.horizontal.circle.fill")
                                    .font(.system(size: 10))
                                    .foregroundStyle(article.category.accentColor)
                                Text(impact)
                                    .font(.system(size: 10, weight: .semibold))
                                    .foregroundStyle(article.category.accentColor)
                                    .lineLimit(1)
                            }
                            .padding(.top, 1)
                        }
                    }
                    
                    // Right Thumbnail
                    NewsThumbnailView(
                        imageURL: article.imageURL,
                        category: article.category,
                        primarySymbol: article.relatedCoinSymbols.first,
                        cornerRadius: 12,
                        iconSize: 22
                    )
                    .frame(width: 78, height: 78)
                }
                
                Divider()
                    .background(Color.theme.secondaryText.opacity(0.1))
                
                // Bottom Meta Row
                HStack(spacing: 8) {
                    Text(article.sourceName)
                        .font(.caption2)
                        .fontWeight(.bold)
                        .foregroundStyle(Color.theme.accent)
                        .lineLimit(1)
                    
                    Text("•")
                        .font(.caption2)
                        .foregroundStyle(Color.theme.secondaryText.opacity(0.5))
                    
                    Text(article.relativeTimeString)
                        .font(.caption2)
                        .foregroundStyle(Color.theme.secondaryText)
                    
                    Text("•")
                        .font(.caption2)
                        .foregroundStyle(Color.theme.secondaryText.opacity(0.5))
                    
                    Text("\(article.readTimeMinutes)m read")
                        .font(.caption2)
                        .foregroundStyle(Color.theme.secondaryText)
                    
                    Spacer()
                    
                    // Coin Symbols
                    HStack(spacing: 4) {
                        ForEach(article.relatedCoinSymbols.prefix(2), id: \.self) { symbol in
                            Text(symbol)
                                .font(.system(size: 9, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color.theme.accent)
                                .padding(.horizontal, 6)
                                .padding(.vertical, 2.5)
                                .background(Color.theme.secondaryText.opacity(0.1))
                                .clipShape(Capsule())
                        }
                    }
                    
                    Button(action: onBookmarkTap) {
                        Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundStyle(isBookmarked ? Color.yellow : Color.theme.secondaryText)
                            .padding(5)
                            .background(Color.theme.secondaryText.opacity(0.08))
                            .clipShape(Circle())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.theme.background)
                    .shadow(color: Color.theme.accent.opacity(0.04), radius: 5, x: 0, y: 2)
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Color.theme.secondaryText.opacity(0.09), lineWidth: 1)
            )
        }
        .buttonStyle(.plain)
    }
}

#Preview {
    VStack(spacing: 12) {
        NewsArticleRowView(
            article: NewsArticleModel.sampleArticles[0],
            isBookmarked: true,
            onTap: {},
            onBookmarkTap: {}
        )
        NewsArticleRowView(
            article: NewsArticleModel.sampleArticles[5],
            isBookmarked: false,
            onTap: {},
            onBookmarkTap: {}
        )
    }
    .padding()
}
