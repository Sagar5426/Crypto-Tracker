//
//  SavedNewsSheet.swift
//  CoinPilot
//
//  Created by Antigravity on 02/12/2026.
//

import SwiftUI

struct SavedNewsSheet: View {
    @Environment(\.dismiss) private var dismiss
    @EnvironmentObject private var marketVM: MarketViewModel
    @ObservedObject var viewModel: NewsViewModel
    
    @State private var activeArticle: NewsArticleModel? = nil
    
    var body: some View {
        NavigationStack {
            Group {
                if viewModel.savedArticles.isEmpty {
                    emptySavedState
                } else {
                    ScrollView(showsIndicators: false) {
                        LazyVStack(spacing: 10) {
                            HStack(spacing: 6) {
                                Image(systemName: "internaldrive.fill")
                                    .font(.caption2)
                                    .foregroundStyle(Color.theme.secondaryText)
                                Text("Stored offline in Core Data • Always available")
                                    .font(.caption2)
                                    .foregroundStyle(Color.theme.secondaryText)
                                Spacer()
                            }
                            .padding(.horizontal)
                            .padding(.top, 4)
                            
                            ForEach(viewModel.savedArticles) { article in
                                NewsArticleRowView(
                                    article: article,
                                    isBookmarked: true,
                                    onTap: {
                                        activeArticle = article
                                    },
                                    onBookmarkTap: {
                                        viewModel.removeSavedArticle(article)
                                    }
                                )
                                .padding(.horizontal)
                                .contextMenu {
                                    Button {
                                        activeArticle = article
                                    } label: {
                                        Label("Read Brief", systemImage: "doc.text")
                                    }
                                    
                                    Button(role: .destructive) {
                                        viewModel.removeSavedArticle(article)
                                    } label: {
                                        Label("Remove from Saved", systemImage: "bookmark.slash")
                                    }
                                    
                                    if let url = article.url {
                                        ShareLink(item: url, subject: Text(article.title)) {
                                            Label("Share Story", systemImage: "square.and.arrow.up")
                                        }
                                    }
                                }
                            }
                        }
                        .padding(.vertical, 12)
                    }
                }
            }
            .background(Color.theme.screenBackground.ignoresSafeArea())
            .navigationTitle("Saved Posts (\(viewModel.savedCount))")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarLeading) {
                    Button("Done") {
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
            .sheet(item: $activeArticle) { article in
                NewsArticleDetailSheet(
                    article: article,
                    isBookmarked: viewModel.isBookmarked(article),
                    onToggleBookmark: {
                        viewModel.toggleBookmark(for: article)
                        if !viewModel.isBookmarked(article) {
                            activeArticle = nil
                        }
                    },
                    onSelectCoin: { coin in
                        activeArticle = nil
                        dismiss()
                        viewModel.selectedCoinForDetail = coin
                    }
                )
                .environmentObject(marketVM)
            }
        }
    }
    
    private var emptySavedState: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.yellow.opacity(0.14))
                    .frame(width: 74, height: 74)
                Image(systemName: "bookmark.slash")
                    .font(.system(size: 30))
                    .foregroundStyle(Color.yellow)
            }
            
            Text("No Saved Posts Yet")
                .font(.headline)
                .fontWeight(.bold)
                .foregroundStyle(Color.theme.accent)
            
            Text("Tap the bookmark icon on any news story to save it permanently in Core Data so you can read it anytime—even after it leaves the live feed.")
                .font(.caption)
                .foregroundStyle(Color.theme.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 36)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}

#Preview {
    SavedNewsSheet(viewModel: NewsViewModel(preloadSampleData: true))
        .environmentObject(DeveloperPreview.instance.homeVM)
}
