//
//  NewsDataService.swift
//  CoinPilot
//
//  Created by Antigravity on 01/12/2026.
//

import Foundation

/// Supported news API providers.
/// To capture BOTH crypto news AND macro / stocks (e.g., NVIDIA) / politics (elections, Fed, policy)
/// that move the crypto market, prefer `.newsDataIO`, `.marketaux`, or `.finnhub`.
enum NewsAPIProvider: Sendable {
    case sample
    case newsDataIO(apiKey: String)
    case marketaux(apiKey: String)
    case finnhub(apiKey: String)
    case cryptoCompare(apiKey: String?)
}

enum NewsAPIConfiguration {
    /// Active NewsData.io API key covering crypto, stocks/NVIDIA, macro/Fed, and political catalysts.
    static let provider: NewsAPIProvider = .newsDataIO(apiKey: "pub_9e235155fd5c475eafc3e40b1ec49ad8")
}

enum NewsServiceError: LocalizedError {
    case invalidURL
    case badServerResponse(statusCode: Int)
    case missingAPIKey
    
    var errorDescription: String? {
        switch self {
        case .invalidURL:
            return "Could not construct a valid news API URL."
        case .badServerResponse(let statusCode):
            return "News server responded with status code \(statusCode)."
        case .missingAPIKey:
            return "An API key is required for the selected news provider."
        }
    }
}

final class NewsDataService: Sendable {
    
    private let session: URLSession
    private static let bookmarksKey = "coinpilot_news_bookmarked_ids"
    
    init(session: URLSession = .shared) {
        self.session = session
    }
    
    var isUsingSampleFeed: Bool {
        if case .sample = NewsAPIConfiguration.provider {
            return true
        }
        return false
    }
    
    func fetchNews() async throws -> [NewsArticleModel] {
        switch NewsAPIConfiguration.provider {
        case .sample:
            try? await Task.sleep(for: .milliseconds(350))
            return NewsArticleModel.sampleArticles
            
        case .newsDataIO(let apiKey):
            return try await fetchFromNewsDataIO(apiKey: apiKey)
            
        case .marketaux(let apiKey):
            return try await fetchFromMarketaux(apiKey: apiKey)
            
        case .finnhub(let apiKey):
            return try await fetchFromFinnhub(apiKey: apiKey)
            
        case .cryptoCompare(let apiKey):
            return try await fetchFromCryptoCompare(apiKey: apiKey)
        }
    }
    
    // MARK: - Bookmarks Persistence
    
    func loadBookmarkedIDs() -> Set<String> {
        let saved = UserDefaults.standard.stringArray(forKey: Self.bookmarksKey) ?? []
        return Set(saved)
    }
    
    func saveBookmarkedIDs(_ ids: Set<String>) {
        UserDefaults.standard.set(Array(ids), forKey: Self.bookmarksKey)
    }
}

// MARK: - Live API Fetchers (Cross-Market + Crypto)
extension NewsDataService {
    
    /// Fetches strictly Crypto, AI/GPU (NVIDIA), and market-moving Fed/policy news concurrently from NewsData.io.
    /// Uses `qInTitle` + `business,technology` categories plus client-side relevance filtering to exclude unrelated politics/spam.
    private func fetchFromNewsDataIO(apiKey: String) async throws -> [NewsArticleModel] {
        guard !apiKey.isEmpty else { throw NewsServiceError.missingAPIKey }
        
        async let cryptoFeed = fetchNewsDataIOQuery(
            apiKey: apiKey,
            titleQuery: "crypto OR bitcoin OR ethereum OR solana OR blockchain OR stablecoin",
            categories: "business,technology"
        )
        
        async let aiGpuAndMacroFeed = fetchNewsDataIOQuery(
            apiKey: apiKey,
            titleQuery: "nvidia OR gpu OR nasdaq OR \"interest rate\" OR \"federal reserve\" OR \"ai chip\"",
            categories: "business,technology"
        )
        
        let (cryptoArticles, aiMacroArticles) = try await (cryptoFeed, aiGpuAndMacroFeed)
        
        var seenIDs = Set<String>()
        var seenTitles = Set<String>()
        let combined = (cryptoArticles + aiMacroArticles).filter { article in
            let normalizedTitle = article.title.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            let isNewID = seenIDs.insert(article.id).inserted
            let isNewTitle = seenTitles.insert(normalizedTitle).inserted
            return isNewID && isNewTitle
        }
        
        return combined.sorted { $0.publishedAt > $1.publishedAt }
    }
    
    private func fetchNewsDataIOQuery(
        apiKey: String,
        titleQuery: String,
        categories: String?
    ) async throws -> [NewsArticleModel] {
        var components = URLComponents(string: "https://newsdata.io/api/1/latest")
        var items = [
            URLQueryItem(name: "apikey", value: apiKey),
            URLQueryItem(name: "language", value: "en"),
            URLQueryItem(name: "removeduplicate", value: "1"),
            URLQueryItem(name: "qInTitle", value: titleQuery)
        ]
        if let categories {
            items.append(URLQueryItem(name: "category", value: categories))
        }
        components?.queryItems = items
        
        guard let url = components?.url else { throw NewsServiceError.invalidURL }
        let (data, response) = try await session.data(from: url)
        try validateHTTPResponse(response)
        
        let decoded = try JSONDecoder().decode(NewsDataIOResponse.self, from: data)
        return (decoded.results ?? [])
            .filter { NewsClassifier.isStrictlyRelevant(title: $0.title, description: $0.description, sourceId: $0.sourceId) }
            .map { $0.toNewsArticleModel() }
    }
    
    /// Fetches cross-asset financial, stock (NVDA/SPY), and crypto news with built-in sentiment from Marketaux
    private func fetchFromMarketaux(apiKey: String) async throws -> [NewsArticleModel] {
        guard !apiKey.isEmpty else { throw NewsServiceError.missingAPIKey }
        
        var components = URLComponents(string: "https://api.marketaux.com/v1/news/all")
        components?.queryItems = [
            URLQueryItem(name: "api_token", value: apiKey),
            URLQueryItem(name: "language", value: "en"),
            URLQueryItem(name: "symbols", value: "BTC-USD,ETH-USD,SOL-USD,NVDA,SPY,QQQ"),
            URLQueryItem(name: "filter_entities", value: "true")
        ]
        
        guard let url = components?.url else { throw NewsServiceError.invalidURL }
        let (data, response) = try await session.data(from: url)
        try validateHTTPResponse(response)
        
        let decoded = try JSONDecoder().decode(MarketauxResponse.self, from: data)
        return decoded.data.map { $0.toNewsArticleModel() }
    }
    
    /// Concurrently fetches both Wall Street / Politics / Macro (`general`) AND Crypto (`crypto`) news from Finnhub
    private func fetchFromFinnhub(apiKey: String) async throws -> [NewsArticleModel] {
        guard !apiKey.isEmpty else { throw NewsServiceError.missingAPIKey }
        
        async let generalNews = fetchFinnhubCategory("general", apiKey: apiKey)
        async let cryptoNews = fetchFinnhubCategory("crypto", apiKey: apiKey)
        
        let combined = try await generalNews + cryptoNews
        var seenIDs = Set<String>()
        let unique = combined.filter { seenIDs.insert($0.id).inserted }
        return unique.sorted { $0.publishedAt > $1.publishedAt }
    }
    
    private func fetchFinnhubCategory(_ category: String, apiKey: String) async throws -> [NewsArticleModel] {
        var components = URLComponents(string: "https://finnhub.io/api/v1/news")
        components?.queryItems = [
            URLQueryItem(name: "category", value: category),
            URLQueryItem(name: "token", value: apiKey)
        ]
        
        guard let url = components?.url else { throw NewsServiceError.invalidURL }
        let (data, response) = try await session.data(from: url)
        try validateHTTPResponse(response)
        
        let decoded = try JSONDecoder().decode([FinnhubArticleDTO].self, from: data)
        return decoded.prefix(25).map { $0.toNewsArticleModel(isCryptoFeed: category == "crypto") }
    }
    
    /// Crypto-only fallback provider (CryptoCompare)
    private func fetchFromCryptoCompare(apiKey: String?) async throws -> [NewsArticleModel] {
        var components = URLComponents(string: "https://min-api.cryptocompare.com/data/v2/news/")
        var queryItems = [URLQueryItem(name: "lang", value: "EN")]
        if let apiKey, !apiKey.isEmpty {
            queryItems.append(URLQueryItem(name: "api_key", value: apiKey))
        }
        components?.queryItems = queryItems
        
        guard let url = components?.url else { throw NewsServiceError.invalidURL }
        let (data, response) = try await session.data(from: url)
        try validateHTTPResponse(response)
        
        let decoded = try JSONDecoder().decode(CryptoCompareNewsResponse.self, from: data)
        return decoded.data.map { $0.toNewsArticleModel() }
    }
    
    private func validateHTTPResponse(_ response: URLResponse) throws {
        guard let http = response as? HTTPURLResponse, (200..<300).contains(http.statusCode) else {
            let code = (response as? HTTPURLResponse)?.statusCode ?? -1
            throw NewsServiceError.badServerResponse(statusCode: code)
        }
    }
}

// MARK: - Classification & Relevance Helpers
private enum NewsClassifier {
    
    private static let exactWordKeywords: [String] = [
        "crypto", "cryptocurrency", "bitcoin", "btc", "ethereum", "eth",
        "solana", "sol", "blockchain", "stablecoin", "defi", "web3", "altcoin",
        "etf", "binance", "coinbase", "hyperliquid", "ripple", "xrp",
        "nvidia", "nvda", "gpu", "gpus", "ai chip", "semiconductor", "openai", "anthropic",
        "nasdaq", "federal reserve", "fed", "interest rate", "inflation", "cpi", "tariff", "tariffs"
    ]
    
    private static let spamTitlePatterns: [String] = [
        "market growth, opportunities",
        "forecast by 203",
        "cagr, reports",
        "industry applications, analysis and forecast",
        "global market size"
    ]
    
    static func isStrictlyRelevant(title: String, description: String?, sourceId: String?) -> Bool {
        let lowerTitle = title.lowercased()
        let combined = "\(title) \(description ?? "")"
        
        // Reject generic PR market-research forecast spam
        if sourceId?.lowercased() == "openpr" {
            return false
        }
        if spamTitlePatterns.contains(where: { lowerTitle.contains($0) }) {
            return false
        }
        
        // Require a word-boundary match on Crypto / AI / GPU / Market-Macro keywords
        return exactWordKeywords.contains(where: { containsWholeTerm($0, in: combined) })
    }
    
    private static func containsWholeTerm(_ term: String, in text: String) -> Bool {
        let escaped = NSRegularExpression.escapedPattern(for: term)
        let pattern = "\\b\(escaped)\\b"
        return text.range(of: pattern, options: [.regularExpression, .caseInsensitive]) != nil
    }
    
    static func cleanText(_ raw: String) -> String {
        var text = raw
            .replacingOccurrences(of: "&#8217;", with: "’")
            .replacingOccurrences(of: "&#8216;", with: "‘")
            .replacingOccurrences(of: "&#8220;", with: "“")
            .replacingOccurrences(of: "&#8221;", with: "”")
            .replacingOccurrences(of: "&#8211;", with: "–")
            .replacingOccurrences(of: "&#8212;", with: "—")
            .replacingOccurrences(of: "&amp;", with: "&")
            .replacingOccurrences(of: "&quot;", with: "\"")
            .replacingOccurrences(of: "&apos;", with: "'")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        
        // Strip common WordPress RSS prefix like "The post <title> appeared first on <site>."
        if text.hasPrefix("The post "), let range = text.range(of: "appeared first on ") {
            let afterSite = text[range.upperBound...]
            if let dotIndex = afterSite.firstIndex(of: ".") {
                let remainder = afterSite[afterSite.index(after: dotIndex)...].trimmingCharacters(in: .whitespacesAndNewlines)
                if !remainder.isEmpty {
                    text = remainder
                }
            }
        }
        return text
    }
    
    static func classifyCategory(text: String, rawCategories: [String] = []) -> NewsCategory {
        let combined = text + " " + rawCategories.joined(separator: " ")
        
        if containsWholeTerm("bitcoin", in: combined) || containsWholeTerm("btc", in: combined) {
            return .bitcoin
        }
        if containsWholeTerm("ethereum", in: combined) || containsWholeTerm("eth", in: combined) {
            return .ethereum
        }
        if containsWholeTerm("nvidia", in: combined) || containsWholeTerm("nvda", in: combined) || containsWholeTerm("gpu", in: combined) || containsWholeTerm("gpus", in: combined) || containsWholeTerm("ai chip", in: combined) || containsWholeTerm("semiconductor", in: combined) || containsWholeTerm("anthropic", in: combined) || containsWholeTerm("nasdaq", in: combined) {
            return .stocksAndTech
        }
        if containsWholeTerm("trump", in: combined) || containsWholeTerm("election", in: combined) || containsWholeTerm("congress", in: combined) || containsWholeTerm("lawmaker", in: combined) || containsWholeTerm("white house", in: combined) || containsWholeTerm("sec", in: combined) || containsWholeTerm("senate", in: combined) || combined.lowercased().contains("regulat") || containsWholeTerm("policy", in: combined) {
            return .politics
        }
        if containsWholeTerm("fed", in: combined) || containsWholeTerm("federal reserve", in: combined) || containsWholeTerm("inflation", in: combined) || containsWholeTerm("cpi", in: combined) || containsWholeTerm("yield", in: combined) || containsWholeTerm("interest rate", in: combined) || containsWholeTerm("tariff", in: combined) || containsWholeTerm("tariffs", in: combined) || containsWholeTerm("treasury", in: combined) || containsWholeTerm("macro", in: combined) {
            return .macro
        }
        return .defi
    }
    
    static func extractSymbols(from text: String) -> [String] {
        let knownTickers = ["BTC", "ETH", "SOL", "NVDA", "XRP", "ADA", "AVAX", "DOGE", "LINK", "FET", "RNDR", "USDC"]
        var matches = knownTickers.filter { containsWholeTerm($0, in: text) }
        if matches.isEmpty {
            if containsWholeTerm("bitcoin", in: text) { matches.append("BTC") }
            if containsWholeTerm("ethereum", in: text) { matches.append("ETH") }
            if containsWholeTerm("solana", in: text) { matches.append("SOL") }
            if containsWholeTerm("nvidia", in: text) { matches.append("NVDA") }
        }
        return Array(matches.prefix(3))
    }
    
    static func inferSentiment(from text: String) -> NewsSentiment {
        let lower = text.lowercased()
        let bearishWords = ["crash", "drop", "fall", "plunge", "selloff", "defeat", "slump", "fear", "hack", "risk-off", "decline", "loss"]
        let bullishWords = ["surge", "rally", "soar", "inflow", "record", "gain", "rebound", "bull", "approve", "milestone", "growth"]
        
        let bearScore = bearishWords.filter { lower.contains($0) }.count
        let bullScore = bullishWords.filter { lower.contains($0) }.count
        
        if bullScore > bearScore { return .bullish }
        if bearScore > bullScore { return .bearish }
        return .neutral
    }
    
    static func parseDate(_ string: String?) -> Date {
        guard let string else { return Date() }
        let iso = ISO8601DateFormatter()
        if let d = iso.date(from: string) { return d }
        
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = TimeZone(secondsFromGMT: 0)
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter.date(from: string) ?? Date()
    }
}

// MARK: - NewsData.io DTOs
private struct NewsDataIOResponse: Decodable {
    let status: String?
    let results: [NewsDataIOArticleDTO]?
}

private struct NewsDataIOArticleDTO: Decodable {
    let articleId: String
    let title: String
    let link: String
    let description: String?
    let pubDate: String?
    let imageUrl: String?
    let sourceId: String?
    let sourceName: String?
    let creator: [String]?
    let category: [String]?
    let sentiment: String?
    
    enum CodingKeys: String, CodingKey {
        case articleId = "article_id"
        case title, link, description, pubDate, creator, category, sentiment
        case imageUrl = "image_url"
        case sourceId = "source_id"
        case sourceName = "source_name"
    }
    
    func toNewsArticleModel() -> NewsArticleModel {
        let cleanedTitle = NewsClassifier.cleanText(title)
        let rawBody = (description?.isEmpty == false) ? (description ?? title) : title
        let cleanedBody = NewsClassifier.cleanText(rawBody)
        let combined = "\(cleanedTitle) \(cleanedBody)"
        let date = NewsClassifier.parseDate(pubDate)
        let cat = NewsClassifier.classifyCategory(text: combined, rawCategories: category ?? [])
        
        let resolvedSentiment: NewsSentiment = {
            switch sentiment?.lowercased() {
            case "positive": return .bullish
            case "negative": return .bearish
            case "neutral": return .neutral
            default: return NewsClassifier.inferSentiment(from: combined)
            }
        }()
        
        return NewsArticleModel(
            id: articleId,
            title: cleanedTitle,
            summary: cleanedBody,
            marketImpactSummary: cat.isCrossMarket ? "Cross-market catalyst monitored for potential spillover into crypto risk appetite." : nil,
            sourceName: sourceName ?? "Global News",
            author: creator?.first,
            publishedAt: date,
            articleURL: link,
            imageURL: (imageUrl?.isEmpty == false) ? imageUrl : nil,
            category: cat,
            sentiment: resolvedSentiment,
            relatedCoinSymbols: NewsClassifier.extractSymbols(from: combined),
            readTimeMinutes: max(2, min(7, cleanedBody.split(separator: " ").count / 150)),
            isBreaking: Date().timeIntervalSince(date) < 3600 * 2
        )
    }
}

// MARK: - Marketaux DTOs
private struct MarketauxResponse: Decodable {
    let data: [MarketauxArticleDTO]
}

private struct MarketauxArticleDTO: Decodable {
    let uuid: String
    let title: String
    let description: String?
    let snippet: String?
    let url: String
    let imageUrl: String?
    let publishedAt: String?
    let source: String?
    let entities: [MarketauxEntityDTO]?
    
    enum CodingKeys: String, CodingKey {
        case uuid, title, description, snippet, url, source, entities
        case imageUrl = "image_url"
        case publishedAt = "published_at"
    }
    
    func toNewsArticleModel() -> NewsArticleModel {
        let body = description ?? snippet ?? title
        let date = NewsClassifier.parseDate(publishedAt)
        let combined = "\(title) \(body)"
        let cat = NewsClassifier.classifyCategory(text: combined)
        
        let avgSentiment = (entities ?? []).compactMap { $0.sentimentScore }.reduce(0, +)
        let sentiment: NewsSentiment = avgSentiment > 0.15 ? .bullish : (avgSentiment < -0.15 ? .bearish : NewsClassifier.inferSentiment(from: combined))
        let symbols = (entities ?? []).compactMap { $0.symbol?.replacingOccurrences(of: "-USD", with: "") }
        
        return NewsArticleModel(
            id: uuid,
            title: title,
            summary: body,
            marketImpactSummary: cat.isCrossMarket ? "Cross-asset equity, macro, or policy driver affecting broader crypto sentiment." : nil,
            sourceName: source ?? "Marketaux",
            author: nil,
            publishedAt: date,
            articleURL: url,
            imageURL: imageUrl,
            category: cat,
            sentiment: sentiment,
            relatedCoinSymbols: symbols.isEmpty ? NewsClassifier.extractSymbols(from: combined) : Array(symbols.prefix(3)),
            readTimeMinutes: 3,
            isBreaking: Date().timeIntervalSince(date) < 3600 * 2
        )
    }
}

private struct MarketauxEntityDTO: Decodable {
    let symbol: String?
    let sentimentScore: Double?
    
    enum CodingKeys: String, CodingKey {
        case symbol
        case sentimentScore = "sentiment_score"
    }
}

// MARK: - Finnhub DTOs
private struct FinnhubArticleDTO: Decodable {
    let id: Int
    let headline: String
    let summary: String
    let source: String
    let url: String
    let image: String?
    let datetime: TimeInterval
    
    func toNewsArticleModel(isCryptoFeed: Bool) -> NewsArticleModel {
        let date = Date(timeIntervalSince1970: datetime)
        let combined = "\(headline) \(summary)"
        let cat = isCryptoFeed
            ? NewsClassifier.classifyCategory(text: combined)
            : NewsClassifier.classifyCategory(text: combined, rawCategories: ["macro"])
        
        return NewsArticleModel(
            id: "finnhub-\(id)",
            title: headline,
            summary: summary.isEmpty ? headline : summary,
            marketImpactSummary: cat.isCrossMarket ? "Broader market event tracked for correlation with Bitcoin & altcoin risk flows." : nil,
            sourceName: source,
            author: nil,
            publishedAt: date,
            articleURL: url,
            imageURL: (image?.isEmpty == false) ? image : nil,
            category: cat,
            sentiment: NewsClassifier.inferSentiment(from: combined),
            relatedCoinSymbols: NewsClassifier.extractSymbols(from: combined),
            readTimeMinutes: 3,
            isBreaking: Date().timeIntervalSince(date) < 3600 * 2
        )
    }
}

// MARK: - CryptoCompare DTOs
private struct CryptoCompareNewsResponse: Decodable {
    let data: [CryptoCompareArticleDTO]
    
    enum CodingKeys: String, CodingKey {
        case data = "Data"
    }
}

private struct CryptoCompareArticleDTO: Decodable {
    let id: String
    let publishedOn: TimeInterval
    let imageURL: String?
    let title: String
    let url: String
    let body: String
    let categories: String
    let sourceInfo: CryptoCompareSourceInfo?
    
    enum CodingKeys: String, CodingKey {
        case id
        case publishedOn = "published_on"
        case imageURL = "imageurl"
        case title
        case url
        case body
        case categories
        case sourceInfo = "source_info"
    }
    
    func toNewsArticleModel() -> NewsArticleModel {
        let publishedDate = Date(timeIntervalSince1970: publishedOn)
        let tags = categories.split(separator: "|").map { String($0).uppercased() }
        let combined = "\(title) \(body)"
        let mappedCategory = NewsClassifier.classifyCategory(text: combined, rawCategories: tags)
        let estimatedMinutes = max(2, min(8, body.split(separator: " ").count / 180))
        
        return NewsArticleModel(
            id: id,
            title: title,
            summary: body,
            marketImpactSummary: nil,
            sourceName: sourceInfo?.name ?? "CryptoWire",
            author: nil,
            publishedAt: publishedDate,
            articleURL: url,
            imageURL: imageURL,
            category: mappedCategory,
            sentiment: NewsClassifier.inferSentiment(from: combined),
            relatedCoinSymbols: Array(tags.prefix(3)),
            readTimeMinutes: estimatedMinutes,
            isBreaking: Date().timeIntervalSince(publishedDate) < 3600 * 2
        )
    }
}

private struct CryptoCompareSourceInfo: Decodable {
    let name: String?
}
