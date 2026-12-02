//
//  NewsViewModel.swift
//  CoinPilot
//
//  Created by Antigravity on 01/12/2026.
//

import SwiftUI

@MainActor
final class NewsViewModel: ObservableObject {
    
    // MARK: - Published State
    @Published private(set) var articles: [NewsArticleModel] = []
    @Published private(set) var savedArticles: [NewsArticleModel] = []
    @Published private(set) var bookmarkedIDs: Set<String> = []
    @Published var selectedCategory: NewsCategory = .all
    @Published var selectedSentimentFilter: NewsSentiment? = nil
    @Published var showSavedPostsSheet: Bool = false
    @Published private(set) var isLoading: Bool = false
    @Published var errorMessage: String? = nil
    @Published var selectedArticle: NewsArticleModel? = nil
    @Published var selectedCoinForDetail: CoinModel? = nil
    
    // MARK: - Dependencies
    private let service: NewsDataService
    private let savedNewsService: SavedNewsDataService
    private var hasLoadedOnce: Bool = false
    
    // MARK: - Init
    init(
        service: NewsDataService = NewsDataService(),
        savedNewsService: SavedNewsDataService? = nil,
        preloadSampleData: Bool = false
    ) {
        self.service = service
        let store = savedNewsService ?? SavedNewsDataService()
        self.savedNewsService = store
        self.savedArticles = store.savedArticles
        self.bookmarkedIDs = store.savedArticleIDs
        
        if preloadSampleData {
            self.articles = NewsArticleModel.sampleArticles
            self.hasLoadedOnce = true
        }
    }
    
    // MARK: - Computed Properties
    
    var isUsingSampleFeed: Bool {
        service.isUsingSampleFeed
    }
    
    var featuredArticles: [NewsArticleModel] {
        let breaking = articles.filter { $0.isBreaking }
        if !breaking.isEmpty {
            return Array(breaking.prefix(4))
        }
        return Array(articles.prefix(3))
    }
    
    var shouldShowFeaturedCarousel: Bool {
        selectedCategory == .all &&
        selectedSentimentFilter == nil &&
        !featuredArticles.isEmpty
    }
    
    var filteredArticles: [NewsArticleModel] {
        var result: [NewsArticleModel]
        
        // 1. Category filter (.saved always pulls directly from CoreData)
        switch selectedCategory {
        case .all:
            result = articles
        case .breaking:
            result = articles.filter { $0.isBreaking }
        case .saved:
            result = savedArticles
        case .stocksAndTech, .politics, .macro, .bitcoin, .ethereum, .defi:
            result = articles.filter { $0.category == selectedCategory }
        }
        
        // 2. Optional sentiment filter
        if let sentiment = selectedSentimentFilter {
            result = result.filter { $0.sentiment == sentiment }
        }
        
        return result
    }
    
    // MARK: - Pulse & Sentiment Metrics
    
    var totalStoriesCount: Int {
        articles.count
    }
    
    var breakingCount: Int {
        articles.filter { $0.isBreaking }.count
    }
    
    var savedCount: Int {
        savedArticles.count
    }
    
    var bullishCount: Int {
        articles.filter { $0.sentiment == .bullish }.count
    }
    
    var neutralCount: Int {
        articles.filter { $0.sentiment == .neutral }.count
    }
    
    var bearishCount: Int {
        articles.filter { $0.sentiment == .bearish }.count
    }
    
    var overallSentiment: NewsSentiment {
        if bullishCount > bearishCount && bullishCount >= neutralCount {
            return .bullish
        } else if bearishCount > bullishCount && bearishCount >= neutralCount {
            return .bearish
        }
        return .neutral
    }
    
    // MARK: - Actions
    
    func loadNewsIfNeeded() async {
        syncSavedArticles()
        guard !hasLoadedOnce else { return }
        await refreshNews()
    }
    
    func refreshNews() async {
        guard !isLoading else { return }
        isLoading = true
        errorMessage = nil
        
        do {
            let fetched = try await service.fetchNews()
            self.articles = fetched.sorted { $0.publishedAt > $1.publishedAt }
            self.hasLoadedOnce = true
        } catch {
            self.errorMessage = error.localizedDescription
            if articles.isEmpty {
                self.articles = NewsArticleModel.sampleArticles
            }
        }
        
        syncSavedArticles()
        isLoading = false
    }
    
    func selectCategory(_ category: NewsCategory) {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.78)) {
            selectedCategory = category
        }
        HapticManager.impact(style: .light)
    }
    
    func selectSentimentFilter(_ sentiment: NewsSentiment?) {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.8)) {
            if selectedSentimentFilter == sentiment {
                selectedSentimentFilter = nil
            } else {
                selectedSentimentFilter = sentiment
            }
        }
        HapticManager.impact(style: .light)
    }
    
    func toggleBookmark(for article: NewsArticleModel) {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) {
            savedNewsService.toggleSave(article: article)
            syncSavedArticles()
        }
        HapticManager.impact(style: .light)
    }
    
    func removeSavedArticle(_ article: NewsArticleModel) {
        withAnimation(.spring(response: 0.28, dampingFraction: 0.75)) {
            savedNewsService.removeSaved(articleID: article.id)
            syncSavedArticles()
        }
        HapticManager.impact(style: .light)
    }
    
    func isBookmarked(_ article: NewsArticleModel) -> Bool {
        bookmarkedIDs.contains(article.id)
    }
    
    func count(for category: NewsCategory) -> Int {
        switch category {
        case .all: return articles.count
        case .breaking: return breakingCount
        case .saved: return savedCount
        case .stocksAndTech, .politics, .macro, .bitcoin, .ethereum, .defi:
            return articles.filter { $0.category == category }.count
        }
    }
    
    func openArticle(_ article: NewsArticleModel) {
        selectedArticle = article
        HapticManager.impact(style: .light)
    }
    
    func openSavedPosts() {
        syncSavedArticles()
        showSavedPostsSheet = true
        HapticManager.impact(style: .light)
    }
    
    func clearFilters() {
        withAnimation(.spring(response: 0.3, dampingFraction: 0.8)) {
            selectedCategory = .all
            selectedSentimentFilter = nil
        }
    }
    
    private func syncSavedArticles() {
        savedArticles = savedNewsService.savedArticles
        bookmarkedIDs = savedNewsService.savedArticleIDs
    }
}
