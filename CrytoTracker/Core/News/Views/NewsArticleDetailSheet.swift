//
//  NewsArticleDetailSheet.swift
//  CoinPilot
//
//  Created by Antigravity on 01/12/2026.
//

import SwiftUI
import SafariServices

struct NewsArticleDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var marketVM: MarketViewModel
    
    let article: NewsArticleModel
    let isBookmarked: Bool
    let onToggleBookmark: () -> Void
    let onSelectCoin: (CoinModel) -> Void
    
    @State private var showSafariReader: Bool = false
    
    private var matchedCoins: [CoinModel] {
        let symbols = Set(article.relatedCoinSymbols.map { $0.uppercased() })
        return marketVM.allCoins.filter { symbols.contains($0.symbol.uppercased()) }
    }
    
    var body: some View {
        NavigationStack {
            ScrollView(showsIndicators: false) {
                VStack(alignment: .leading, spacing: 18) {
                    // Hero Banner
                    ZStack(alignment: .bottomLeading) {
                        NewsThumbnailView(
                            imageURL: article.imageURL,
                            category: article.category,
                            primarySymbol: article.relatedCoinSymbols.first,
                            cornerRadius: 18,
                            iconSize: 42
                        )
                        .frame(height: 190)
                        .frame(maxWidth: .infinity)
                        
                        // Top Overlay Badges
                        VStack {
                            HStack(spacing: 8) {
                                if article.isBreaking {
                                    HStack(spacing: 4) {
                                        Image(systemName: "bolt.fill")
                                            .font(.system(size: 10, weight: .bold))
                                        Text("BREAKING")
                                            .font(.system(size: 10, weight: .black))
                                    }
                                    .foregroundStyle(.white)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color.orange)
                                    .clipShape(Capsule())
                                }
                                
                                Text(article.category.rawValue)
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(article.category.accentColor)
                                    .padding(.horizontal, 10)
                                    .padding(.vertical, 5)
                                    .background(Color.theme.background.opacity(0.92))
                                    .clipShape(Capsule())
                                
                                Spacer()
                                
                                HStack(spacing: 4) {
                                    Image(systemName: article.sentiment.systemImage)
                                        .font(.system(size: 10, weight: .bold))
                                    Text(article.sentiment.rawValue)
                                        .font(.system(size: 11, weight: .bold))
                                }
                                .foregroundStyle(article.sentiment.tintColor)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 5)
                                .background(Color.theme.background.opacity(0.92))
                                .clipShape(Capsule())
                            }
                            Spacer()
                        }
                        .padding(12)
                    }
                    
                    // Headline
                    Text(article.title)
                        .font(.system(size: 22, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.theme.accent)
                        .fixedSize(horizontal: false, vertical: true)
                    
                    // Publisher & Metadata Card
                    HStack(spacing: 12) {
                        ZStack {
                            Circle()
                                .fill(article.category.accentColor.opacity(0.15))
                                .frame(width: 38, height: 38)
                            Image(systemName: "newspaper.fill")
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(article.category.accentColor)
                        }
                        
                        VStack(alignment: .leading, spacing: 2) {
                            Text(article.sourceName)
                                .font(.subheadline)
                                .fontWeight(.bold)
                                .foregroundStyle(Color.theme.accent)
                            
                            HStack(spacing: 6) {
                                if let author = article.author, !author.isEmpty {
                                    Text(author)
                                    Text("•")
                                }
                                Text(article.formattedDateString)
                            }
                            .font(.caption2)
                            .foregroundStyle(Color.theme.secondaryText)
                        }
                        
                        Spacer()
                        
                        Text("\(article.readTimeMinutes) min read")
                            .font(.caption2)
                            .fontWeight(.semibold)
                            .foregroundStyle(Color.theme.secondaryText)
                            .padding(.horizontal, 8)
                            .padding(.vertical, 4)
                            .background(Color.theme.secondaryText.opacity(0.1))
                            .clipShape(Capsule())
                    }
                    .padding(12)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.theme.background)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Color.theme.secondaryText.opacity(0.1), lineWidth: 1)
                    )
                    
                    // Story Summary
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Key Takeaways")
                            .font(.caption)
                            .fontWeight(.bold)
                            .foregroundStyle(Color.theme.secondaryText)
                            .textCase(.uppercase)
                            .tracking(0.6)
                        
                        Text(article.summary)
                            .font(.body)
                            .foregroundStyle(Color.theme.accent.opacity(0.92))
                            .lineSpacing(5)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .fill(Color.theme.background)
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Color.theme.secondaryText.opacity(0.1), lineWidth: 1)
                    )
                    
                    // Why It Matters for Crypto (Cross-Market Impact Card)
                    if let impact = article.marketImpactSummary, !impact.isEmpty {
                        VStack(alignment: .leading, spacing: 8) {
                            HStack(spacing: 6) {
                                Image(systemName: "bolt.horizontal.circle.fill")
                                    .foregroundStyle(article.category.accentColor)
                                Text("Crypto Market Impact")
                                    .font(.caption)
                                    .fontWeight(.bold)
                                    .foregroundStyle(article.category.accentColor)
                                    .textCase(.uppercase)
                                    .tracking(0.6)
                            }
                            
                            Text(impact)
                                .font(.subheadline)
                                .fontWeight(.medium)
                                .foregroundStyle(Color.theme.accent)
                                .lineSpacing(4)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(article.category.accentColor.opacity(0.08))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(article.category.accentColor.opacity(0.22), lineWidth: 1)
                        )
                    }
                    
                    // Mentioned Assets (Live Prices when matched in MarketViewModel)
                    if !article.relatedCoinSymbols.isEmpty {
                        relatedAssetsSection
                    }
                    
                    // Primary CTA: Read Full Article in In-App Safari
                    if article.url != nil {
                        Button {
                            showSafariReader = true
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: "safari.fill")
                                Text("Read Full Article on \(article.sourceName)")
                                    .fontWeight(.bold)
                                Image(systemName: "arrow.up.right")
                                    .font(.caption.bold())
                            }
                            .font(.subheadline)
                            .foregroundStyle(Color.theme.background)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Color.theme.accent)
                            .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
                            .shadow(color: Color.theme.accent.opacity(0.2), radius: 6, x: 0, y: 3)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding()
                .padding(.bottom, 24)
            }
            .background(Color.theme.screenBackground.ignoresSafeArea())
            .navigationTitle("Story Brief")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Close") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
                
                ToolbarItemGroup(placement: .topBarTrailing) {
                    Button {
                        onToggleBookmark()
                    } label: {
                        Image(systemName: isBookmarked ? "bookmark.fill" : "bookmark")
                            .foregroundStyle(isBookmarked ? Color.yellow : Color.theme.accent)
                    }
                    
                    if let url = article.url {
                        ShareLink(item: url, subject: Text(article.title)) {
                            Image(systemName: "square.and.arrow.up")
                                .foregroundStyle(Color.theme.accent)
                        }
                    }
                }
            }
            .sheet(isPresented: $showSafariReader) {
                if let url = article.url {
                    SafariWebView(url: url)
                        .ignoresSafeArea()
                }
            }
        }
    }
    
    private var relatedAssetsSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("Mentioned Assets")
                .font(.caption)
                .fontWeight(.bold)
                .foregroundStyle(Color.theme.secondaryText)
                .textCase(.uppercase)
                .tracking(0.6)
            
            if !matchedCoins.isEmpty {
                VStack(spacing: 8) {
                    ForEach(matchedCoins) { coin in
                        let pct = coin.priceChangePercentage24H ?? 0
                        let isPositive = pct >= 0
                        
                        Button {
                            dismiss()
                            onSelectCoin(coin)
                        } label: {
                            HStack(spacing: 10) {
                                CoinImageView(coin: coin)
                                    .frame(width: 28, height: 28)
                                
                                VStack(alignment: .leading, spacing: 1) {
                                    Text(coin.name)
                                        .font(.subheadline)
                                        .fontWeight(.bold)
                                        .foregroundStyle(Color.theme.accent)
                                    Text(coin.symbol.uppercased())
                                        .font(.caption2)
                                        .fontWeight(.semibold)
                                        .foregroundStyle(Color.theme.secondaryText)
                                }
                                
                                Spacer()
                                
                                VStack(alignment: .trailing, spacing: 2) {
                                    Text(coin.currentPrice.asFormattedPrice())
                                        .font(.subheadline)
                                        .fontWeight(.bold)
                                        .foregroundStyle(Color.theme.accent)
                                    
                                    Text((isPositive ? "+" : "") + pct.asPercentString())
                                        .font(.caption2)
                                        .fontWeight(.bold)
                                        .foregroundStyle(isPositive ? Color.theme.green : Color.theme.red)
                                }
                                
                                Image(systemName: "chevron.right")
                                    .font(.caption2.bold())
                                    .foregroundStyle(Color.theme.secondaryText)
                            }
                            .padding(10)
                            .background(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .fill(Color.theme.background)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 12, style: .continuous)
                                    .stroke(Color.theme.secondaryText.opacity(0.1), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            } else {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(article.relatedCoinSymbols, id: \.self) { symbol in
                            Text(symbol)
                                .font(.system(size: 12, weight: .bold, design: .monospaced))
                                .foregroundStyle(Color.theme.accent)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 6)
                                .background(Color.theme.background)
                                .clipShape(Capsule())
                                .overlay(
                                    Capsule()
                                        .stroke(Color.theme.secondaryText.opacity(0.15), lineWidth: 1)
                                )
                        }
                    }
                }
            }
        }
    }
}

// MARK: - In-App Safari Controller Wrapper
private struct SafariWebView: UIViewControllerRepresentable {
    let url: URL
    
    func makeUIViewController(context: Context) -> SFSafariViewController {
        let controller = SFSafariViewController(url: url)
        controller.preferredControlTintColor = UIColor(Color.theme.accent)
        return controller
    }
    
    func updateUIViewController(_ uiViewController: SFSafariViewController, context: Context) {}
}

#Preview {
    NewsArticleDetailSheet(
        article: NewsArticleModel.sampleArticles[0],
        isBookmarked: true,
        onToggleBookmark: {},
        onSelectCoin: { _ in }
    )
    .environmentObject(DeveloperPreview.instance.homeVM)
}
