//
//  NewsView.swift
//  CoinPilot
//
//  Created by Antigravity on 01/12/2026.
//

import SwiftUI
import SwiftfulUI

@MainActor
struct NewsView: View {
    
    @Environment(\.colorScheme) private var colorScheme
    @EnvironmentObject private var marketVM: MarketViewModel
    
    // MARK: - View Model
    @StateObject private var viewModel: NewsViewModel
    
    // MARK: - Layout State
    @State private var scrollViewOffset: CGFloat = 0
    @State private var topSafeAreaInset: CGFloat = 59
    @State private var topSectionHeight: CGFloat = 68
    
    // MARK: - Initializer
    init(viewModel: NewsViewModel? = nil) {
        self._viewModel = StateObject(wrappedValue: viewModel ?? NewsViewModel())
    }
    
    var body: some View {
        NavigationStack {
            ZStack(alignment: .top) {
                // Base adaptive background
                Color.theme.screenBackground
                    .ignoresSafeArea()
                
                // Dynamic ambient news gradient glow
                backgroundGradientLayer
                
                // Scrollable content with collapsible top header & pulse card, plus sticky filter chips
                scrollViewLayer
            }
            .background(
                GeometryReader { geo in
                    Color.clear
                        .onAppear {
                            if geo.safeAreaInsets.top > 0 {
                                topSafeAreaInset = geo.safeAreaInsets.top
                            }
                        }
                        .onChange(of: geo.safeAreaInsets.top) { _, newValue in
                            if newValue > 0 {
                                topSafeAreaInset = newValue
                            }
                        }
                }
            )
            .toolbar(.hidden, for: .navigationBar)
            .task {
                await viewModel.loadNewsIfNeeded()
            }
            .sheet(item: $viewModel.selectedArticle) { article in
                NewsArticleDetailSheet(
                    article: article,
                    isBookmarked: viewModel.isBookmarked(article),
                    onToggleBookmark: {
                        viewModel.toggleBookmark(for: article)
                    },
                    onSelectCoin: { coin in
                        viewModel.selectedCoinForDetail = coin
                    }
                )
                .environmentObject(marketVM)
            }
            .sheet(isPresented: $viewModel.showSavedPostsSheet) {
                SavedNewsSheet(viewModel: viewModel)
                    .environmentObject(marketVM)
            }
            .fullScreenCover(item: $viewModel.selectedCoinForDetail) { coin in
                NavigationStack {
                    CoinDetailView(coin: coin)
                }
            }
        }
    }
}

// MARK: - Collapse & Fade Progress
extension NewsView {
    
    private var collapseProgress: Double {
        guard scrollViewOffset < 0 else { return 0.0 }
        let collapseDistance = max(1.0, topSectionHeight - 10)
        return min(1.0, Double(-scrollViewOffset / collapseDistance))
    }
    
    private var headerFadeOpacity: Double {
        let progress = min(1.0, max(0.0, collapseProgress / 0.65))
        return 1.0 - (progress * progress)
    }
    
    private var contentFadeOpacity: Double {
        max(0.0, 1.0 - collapseProgress)
    }
    
    private var chipRowBackgroundOpacity: Double {
        min(1.0, max(0.0, collapseProgress / 0.80))
    }
    
    private var safeAreaCoverOpacity: Double {
        min(1.0, max(0.0, (collapseProgress - 0.75) / 0.20))
    }
}

// MARK: - Ambient Background, Header & Scroll Content
extension NewsView {
    
    private var backgroundGradientLayer: some View {
        ZStack {
            LinearGradient(
                stops: [
                    .init(color: (colorScheme == .dark ? Color.indigo.opacity(0.20) : Color.blue.opacity(0.08)), location: 0.0),
                    .init(color: (colorScheme == .dark ? Color.cyan.opacity(0.08) : Color.cyan.opacity(0.04)), location: 0.38),
                    .init(color: Color.clear, location: 1.0)
                ],
                startPoint: .top,
                endPoint: .bottom
            )
            
            RadialGradient(
                gradient: Gradient(colors: [
                    Color.cyan.opacity(colorScheme == .dark ? 0.14 : 0.08),
                    Color.clear
                ]),
                center: .topTrailing,
                startRadius: 20,
                endRadius: 280
            )
            
            RadialGradient(
                gradient: Gradient(colors: [
                    Color.indigo.opacity(colorScheme == .dark ? 0.16 : 0.07),
                    Color.clear
                ]),
                center: .topLeading,
                startRadius: 20,
                endRadius: 260
            )
        }
        .ignoresSafeArea(edges: .top)
        .frame(height: 360 + max(0, scrollViewOffset))
        .offset(y: min(0, scrollViewOffset))
        .opacity(contentFadeOpacity)
        .allowsHitTesting(false)
    }
    
    private var topCollapsibleSection: some View {
        HeaderView(
            title: "News",
            isLoading: viewModel.isLoading,
            showLiveBadge: !viewModel.isUsingSampleFeed,
            showSearchButton: false,
            savedCount: viewModel.savedCount,
            onSavedTap: {
                viewModel.openSavedPosts()
            },
            onRefresh: {
                Task {
                    await viewModel.refreshNews()
                }
            }
        )
        .opacity(headerFadeOpacity)
        .scaleEffect(1.0 - (collapseProgress * 0.03), anchor: .top)
        .offset(y: min(0, -scrollViewOffset * 0.15))
        .background(
            GeometryReader { geo in
                Color.clear
                    .onAppear {
                        if geo.size.height > 0 {
                            topSectionHeight = geo.size.height + 10
                        }
                    }
                    .onChange(of: geo.size.height) { _, newHeight in
                        if newHeight > 0 {
                            topSectionHeight = newHeight + 10
                        }
                    }
            }
        )
    }
    
    private var scrollViewLayer: some View {
        ScrollViewWithOnScrollChanged(
            .vertical,
            showsIndicators: false,
            content: {
                LazyVStack(spacing: 14, pinnedViews: [.sectionHeaders]) {
                    topCollapsibleSection
                        .zIndex(1)
                    
                    Section {
                        // Featured Breaking Carousel (only in All view without sentiment filter)
                        if viewModel.shouldShowFeaturedCarousel {
                            featuredCarouselSection
                                .transition(.opacity.combined(with: .scale(scale: 0.98, anchor: .top)))
                        }
                        
                        // Sentiment Filter Strip & Story Count Header
                        feedSectionHeader
                        
                        // Main Feed / Skeleton / Empty States
                        if viewModel.isLoading && viewModel.articles.isEmpty {
                            loadingSkeletonList
                        } else if viewModel.filteredArticles.isEmpty {
                            emptyStateView
                        } else {
                            articlesLazyList
                        }
                    } header: {
                        categoryChipsRow
                            .zIndex(10)
                    }
                }
                .padding(.bottom, 28)
            },
            onScrollChanged: { offset in
                scrollViewOffset = offset.y
            }
        )
        .refreshable {
            await viewModel.refreshNews()
        }
    }
}

// MARK: - Sticky Category Chips
extension NewsView {
    
    private var categoryChipsRow: some View {
        VStack(spacing: 0) {
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(NewsCategory.allCases) { category in
                        let isSelected = viewModel.selectedCategory == category
                        let count = viewModel.count(for: category)
                        
                        Button {
                            viewModel.selectCategory(category)
                        } label: {
                            HStack(spacing: 5) {
                                Image(systemName: category.systemImage)
                                    .font(.system(size: 10, weight: .bold))
                                
                                Text(category.rawValue)
                                    .font(.system(size: 13, weight: isSelected ? .bold : .medium))
                                
                                if category == .saved && count > 0 {
                                    Text("\(count)")
                                        .font(.system(size: 10, weight: .bold))
                                        .padding(.horizontal, 5)
                                        .padding(.vertical, 1)
                                        .background(
                                            Capsule()
                                                .fill(isSelected ? Color.theme.background.opacity(0.22) : Color.theme.secondaryText.opacity(0.15))
                                        )
                                }
                            }
                            .padding(.horizontal, 13)
                            .padding(.vertical, 7)
                            .background(
                                ZStack {
                                    Capsule()
                                        .fill(Color.theme.screenBackground)
                                    Capsule()
                                        .fill(isSelected ? Color.theme.accent : Color.theme.secondaryText.opacity(0.12))
                                }
                            )
                            .overlay(
                                Capsule()
                                    .stroke(isSelected ? Color.clear : Color.theme.secondaryText.opacity(0.14), lineWidth: 1)
                            )
                            .foregroundStyle(isSelected ? Color.theme.background : Color.theme.secondaryText)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 8)
            }
            
            Rectangle()
                .fill(Color.theme.secondaryText.opacity(0.22))
                .frame(height: 1)
                .opacity(chipRowBackgroundOpacity)
        }
        .background(
            ZStack(alignment: .top) {
                Color.theme.screenBackground
                    .opacity(chipRowBackgroundOpacity)
                
                Color.theme.screenBackground
                    .frame(height: topSafeAreaInset + 2)
                    .offset(y: -topSafeAreaInset)
                    .ignoresSafeArea(edges: .top)
                    .opacity(safeAreaCoverOpacity)
            }
        )
        .compositingGroup()
    }
}

// MARK: - Featured Carousel, Sentiment Strip & Articles Feed
extension NewsView {
    
    private var featuredCarouselSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "flame.fill")
                    .font(.caption)
                    .foregroundStyle(Color.orange)
                Text("Top Stories")
                    .font(.subheadline)
                    .fontWeight(.bold)
                    .foregroundStyle(Color.theme.accent)
                
                Spacer()
                
                Text("Swipe")
                    .font(.caption2)
                    .fontWeight(.medium)
                    .foregroundStyle(Color.theme.secondaryText)
            }
            .padding(.horizontal)
            
            ScrollView(.horizontal, showsIndicators: false) {
                LazyHStack(spacing: 12) {
                    ForEach(viewModel.featuredArticles) { article in
                        NewsFeaturedCardView(
                            article: article,
                            isBookmarked: viewModel.isBookmarked(article),
                            onTap: {
                                viewModel.openArticle(article)
                            },
                            onBookmarkTap: {
                                viewModel.toggleBookmark(for: article)
                            }
                        )
                    }
                }
                .padding(.horizontal)
                .padding(.vertical, 2)
            }
        }
    }
    
    private var feedSectionHeader: some View {
        VStack(spacing: 8) {
            HStack {
                Text(viewModel.selectedCategory == .all ? "Latest Feed" : "\(viewModel.selectedCategory.rawValue) News")
                    .font(.headline)
                    .fontWeight(.bold)
                    .foregroundStyle(Color.theme.accent)
                
                Text("(\(viewModel.filteredArticles.count))")
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundStyle(Color.theme.secondaryText)
                
                Spacer()
                
                // Sentiment Quick Filter Menu
                Menu {
                    Button {
                        viewModel.selectSentimentFilter(nil)
                    } label: {
                        Label("All Sentiments", systemImage: viewModel.selectedSentimentFilter == nil ? "checkmark" : "line.3.horizontal.decrease.circle")
                    }
                    
                    ForEach(NewsSentiment.allCases) { sentiment in
                        Button {
                            viewModel.selectSentimentFilter(sentiment)
                        } label: {
                            Label(
                                sentiment.rawValue,
                                systemImage: viewModel.selectedSentimentFilter == sentiment ? "checkmark" : sentiment.systemImage
                            )
                        }
                    }
                } label: {
                    HStack(spacing: 5) {
                        Image(systemName: "line.3.horizontal.decrease.circle")
                            .font(.system(size: 12, weight: .semibold))
                        Text(viewModel.selectedSentimentFilter?.rawValue ?? "Sentiment")
                            .font(.caption)
                            .fontWeight(.semibold)
                    }
                    .foregroundStyle(viewModel.selectedSentimentFilter?.tintColor ?? Color.theme.accent)
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        Capsule()
                            .fill((viewModel.selectedSentimentFilter?.tintColor ?? Color.theme.secondaryText).opacity(0.12))
                    )
                }
            }
            .padding(.horizontal)
        }
    }
    
    private var articlesLazyList: some View {
        LazyVStack(spacing: 10) {
            ForEach(viewModel.filteredArticles) { article in
                NewsArticleRowView(
                    article: article,
                    isBookmarked: viewModel.isBookmarked(article),
                    onTap: {
                        viewModel.openArticle(article)
                    },
                    onBookmarkTap: {
                        viewModel.toggleBookmark(for: article)
                    }
                )
                .padding(.horizontal)
                .contextMenu {
                    Button {
                        viewModel.openArticle(article)
                    } label: {
                        Label("Read Brief", systemImage: "doc.text")
                    }
                    
                    Button {
                        viewModel.toggleBookmark(for: article)
                    } label: {
                        Label(
                            viewModel.isBookmarked(article) ? "Remove Bookmark" : "Save Story",
                            systemImage: viewModel.isBookmarked(article) ? "bookmark.slash" : "bookmark"
                        )
                    }
                    
                    if let url = article.url {
                        ShareLink(item: url, subject: Text(article.title)) {
                            Label("Share Story", systemImage: "square.and.arrow.up")
                        }
                    }
                }
            }
        }
    }
    
    private var loadingSkeletonList: some View {
        LazyVStack(spacing: 10) {
            ForEach(0..<4, id: \.self) { _ in
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Color.theme.background)
                    .frame(height: 132)
                    .overlay(
                        RoundedRectangle(cornerRadius: 14, style: .continuous)
                            .stroke(Color.theme.secondaryText.opacity(0.08), lineWidth: 1)
                    )
                    .padding(.horizontal)
                    .redacted(reason: .placeholder)
            }
        }
    }
    
    private var emptyStateView: some View {
        VStack(spacing: 14) {
            ZStack {
                Circle()
                    .fill(Color.theme.accent.opacity(0.08))
                    .frame(width: 72, height: 72)
                Image(systemName: viewModel.selectedCategory == .saved ? "bookmark.slash" : "newspaper")
                    .font(.system(size: 30))
                    .foregroundStyle(Color.theme.secondaryText)
            }
            
            Text(emptyStateTitle)
                .font(.headline)
                .fontWeight(.bold)
                .foregroundStyle(Color.theme.accent)
            
            Text(emptyStateSubtitle)
                .font(.caption)
                .foregroundStyle(Color.theme.secondaryText)
                .multilineTextAlignment(.center)
                .padding(.horizontal, 32)
            
            if viewModel.selectedCategory != .all || viewModel.selectedSentimentFilter != nil {
                Button {
                    viewModel.clearFilters()
                } label: {
                    Text("Reset Filters")
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundStyle(Color.theme.background)
                        .padding(.horizontal, 18)
                        .padding(.vertical, 9)
                        .background(Color.theme.accent)
                        .clipShape(Capsule())
                }
                .buttonStyle(.plain)
                .padding(.top, 4)
            }
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 42)
    }
    
    private var emptyStateTitle: String {
        if viewModel.selectedCategory == .saved {
            return "No Saved Stories Yet"
        }
        return "No Matching Stories"
    }
    
    private var emptyStateSubtitle: String {
        if viewModel.selectedCategory == .saved {
            return "Tap the bookmark icon on any story to save it permanently in Core Data."
        }
        return "Try switching categories or clearing the active sentiment filter."
    }
}

#Preview {
    NewsView(viewModel: NewsViewModel(preloadSampleData: true))
        .environmentObject(DeveloperPreview.instance.homeVM)
}
