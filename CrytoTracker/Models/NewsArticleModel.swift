//
//  NewsArticleModel.swift
//  CoinPilot
//
//  Created by Antigravity on 01/12/2026.
//

import Foundation
import SwiftUI

enum NewsSentiment: String, Codable, CaseIterable, Identifiable, Sendable {
    case bullish = "Bullish"
    case neutral = "Neutral"
    case bearish = "Bearish"
    
    var id: String { rawValue }
    
    var systemImage: String {
        switch self {
        case .bullish: return "arrow.up.right"
        case .neutral: return "minus"
        case .bearish: return "arrow.down.right"
        }
    }
    
    var tintColor: Color {
        switch self {
        case .bullish: return Color.theme.green
        case .neutral: return Color.theme.secondaryText
        case .bearish: return Color.theme.red
        }
    }
}

enum NewsCategory: String, Codable, CaseIterable, Identifiable, Sendable {
    case all = "All"
    case breaking = "Breaking"
    case stocksAndTech = "Stocks & Tech"
    case politics = "Politics"
    case macro = "Macro & Fed"
    case bitcoin = "Bitcoin"
    case ethereum = "Ethereum"
    case defi = "DeFi & Alts"
    case saved = "Saved"
    
    var id: String { rawValue }
    
    var systemImage: String {
        switch self {
        case .all: return "newspaper.fill"
        case .breaking: return "bolt.fill"
        case .stocksAndTech: return "cpu.fill"
        case .politics: return "building.columns.fill"
        case .macro: return "chart.line.uptrend.xyaxis"
        case .bitcoin: return "bitcoinsign.circle.fill"
        case .ethereum: return "diamond.fill"
        case .defi: return "square.stack.3d.up.fill"
        case .saved: return "bookmark.fill"
        }
    }
    
    var accentColor: Color {
        switch self {
        case .all: return Color.theme.accent
        case .breaking: return Color.orange
        case .stocksAndTech: return Color.teal
        case .politics: return Color.blue
        case .macro: return Color.pink
        case .bitcoin: return Color.orange
        case .ethereum: return Color.indigo
        case .defi: return Color.purple
        case .saved: return Color.yellow
        }
    }
    
    var isCrossMarket: Bool {
        switch self {
        case .stocksAndTech, .politics, .macro:
            return true
        default:
            return false
        }
    }
}

struct NewsArticleModel: Identifiable, Codable, Equatable, Hashable, Sendable {
    let id: String
    let title: String
    let summary: String
    let marketImpactSummary: String?
    let sourceName: String
    let author: String?
    let publishedAt: Date
    let articleURL: String
    let imageURL: String?
    let category: NewsCategory
    let sentiment: NewsSentiment
    let relatedCoinSymbols: [String]
    let readTimeMinutes: Int
    let isBreaking: Bool
    
    var url: URL? {
        URL(string: articleURL)
    }
    
    var relativeTimeString: String {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .abbreviated
        return formatter.localizedString(for: publishedAt, relativeTo: Date())
    }
    
    var formattedDateString: String {
        publishedAt.asMediumDateTimeString()
    }
}

// MARK: - Curated Cross-Market & Crypto Sample Feed
extension NewsArticleModel {
    static var sampleArticles: [NewsArticleModel] {
        let now = Date()
        return [
            NewsArticleModel(
                id: "news-nvda-selloff-crypto",
                title: "NVIDIA & Semiconductor Selloff Triggers Risk-Off Pullback Across Bitcoin and AI Tokens",
                summary: "A sharp drop in NVIDIA and mega-cap chipmakers dragged the Nasdaq lower on heavy institutional volume, spilling directly into high-beta crypto assets and decentralized AI compute tokens as traders reduced leveraged risk.",
                marketImpactSummary: "High correlation between Nasdaq tech risk appetite and crypto liquidity pushed BTC, SOL, and AI tokens lower during the selloff.",
                sourceName: "Bloomberg Markets",
                author: "Alex Rivera",
                publishedAt: now.addingTimeInterval(-14 * 60),
                articleURL: "https://www.bloomberg.com",
                imageURL: nil,
                category: .stocksAndTech,
                sentiment: .bearish,
                relatedCoinSymbols: ["NVDA", "BTC", "RNDR", "FET"],
                readTimeMinutes: 4,
                isBreaking: true
            ),
            NewsArticleModel(
                id: "news-politics-election-shift",
                title: "Political Shift & Policy Uncertainty Weigh on Crypto Markets Following Key Election Outcome",
                summary: "Digital assets retreated after unexpected political results raised fresh questions around future US tax policy, regulatory leadership, and the pace of pro-crypto legislation in Congress.",
                marketImpactSummary: "Heightened policy uncertainty sparked short-term profit taking across Bitcoin, exchanges, and US-linked altcoins.",
                sourceName: "Reuters",
                author: "Hannah Brooks",
                publishedAt: now.addingTimeInterval(-32 * 60),
                articleURL: "https://www.reuters.com",
                imageURL: nil,
                category: .politics,
                sentiment: .bearish,
                relatedCoinSymbols: ["BTC", "ETH", "SOL", "XRP"],
                readTimeMinutes: 5,
                isBreaking: true
            ),
            NewsArticleModel(
                id: "news-fed-yields-macro",
                title: "Hotter Inflation Print Lifts Treasury Yields, Pressuring Equities and Crypto Spot Flows",
                summary: "US 10-year yields climbed after core services inflation surprised slightly above consensus, prompting derivatives desks to dial back near-term rate cut odds across risk assets.",
                marketImpactSummary: "Higher real yields and a firmer US Dollar typically tighten global liquidity for Bitcoin and speculative altcoins.",
                sourceName: "Financial Times",
                author: "Claire Bennett",
                publishedAt: now.addingTimeInterval(-1.2 * 3600),
                articleURL: "https://www.ft.com",
                imageURL: nil,
                category: .macro,
                sentiment: .bearish,
                relatedCoinSymbols: ["DXY", "BTC", "ETH"],
                readTimeMinutes: 4,
                isBreaking: true
            ),
            NewsArticleModel(
                id: "news-btc-etf-inflows",
                title: "Spot Bitcoin ETFs Absorb Dip Buying With $920M in Net Institutional Inflows",
                summary: "Despite broader equity volatility, wealth-management platforms and ETF market makers stepped in to accumulate spot Bitcoin exposure during intraday pullbacks.",
                marketImpactSummary: "Sustained ETF demand helped cushion BTC downside relative to high-beta tech stocks.",
                sourceName: "CoinDesk",
                author: "Elena Vance",
                publishedAt: now.addingTimeInterval(-2.3 * 3600),
                articleURL: "https://www.coindesk.com",
                imageURL: nil,
                category: .bitcoin,
                sentiment: .bullish,
                relatedCoinSymbols: ["BTC"],
                readTimeMinutes: 4,
                isBreaking: false
            ),
            NewsArticleModel(
                id: "news-eth-pectra-finality",
                title: "Ethereum Core Developers Lock Mainnet Timeline for Next Execution & Blob Scaling Upgrade",
                summary: "Client teams finalized testnet benchmarks showing a 42% improvement in Layer-2 rollup calldata throughput alongside smart account UX improvements for wallet native batching.",
                marketImpactSummary: "Lower L2 settlement fees support Ethereum ecosystem activity and validator revenue.",
                sourceName: "The Block",
                author: "Marcus Chen",
                publishedAt: now.addingTimeInterval(-3.5 * 3600),
                articleURL: "https://www.theblock.co",
                imageURL: nil,
                category: .ethereum,
                sentiment: .bullish,
                relatedCoinSymbols: ["ETH", "ARB", "OP"],
                readTimeMinutes: 5,
                isBreaking: false
            ),
            NewsArticleModel(
                id: "news-ai-earnings-nasdaq-rebound",
                title: "Cloud & AI Capex Guidance Sparks Tech Futures Rebound Ahead of US Market Open",
                summary: "Hyperscaler infrastructure spending forecasts steadied semiconductor sentiment after recent volatility, helping Nasdaq futures and crypto-linked equities stabilize.",
                marketImpactSummary: "Stabilizing tech sentiment often restores risk-on flows into BTC, SOL, and decentralized compute networks.",
                sourceName: "CNBC",
                author: "Jordan Lin",
                publishedAt: now.addingTimeInterval(-5 * 3600),
                articleURL: "https://www.cnbc.com",
                imageURL: nil,
                category: .stocksAndTech,
                sentiment: .bullish,
                relatedCoinSymbols: ["NVDA", "BTC", "SOL", "FET"],
                readTimeMinutes: 3,
                isBreaking: false
            ),
            NewsArticleModel(
                id: "news-global-stablecoin-framework",
                title: "European and APAC Regulators Align on Cross-Border Stablecoin Reserve Disclosures",
                summary: "New joint supervisory guidance mandates daily reserve attestations and segregated custody for fiat-backed payment tokens, creating clearer compliance pathways for institutional settlement.",
                marketImpactSummary: "Clearer reserve rules reduce systemic stablecoin risk and encourage bank settlement adoption.",
                sourceName: "Blockworks",
                author: "Sophia Patel",
                publishedAt: now.addingTimeInterval(-6.5 * 3600),
                articleURL: "https://blockworks.co",
                imageURL: nil,
                category: .politics,
                sentiment: .neutral,
                relatedCoinSymbols: ["USDC", "USDT", "ETH"],
                readTimeMinutes: 6,
                isBreaking: false
            ),
            NewsArticleModel(
                id: "news-sol-defi-tvl",
                title: "Solana DeFi Volume Surpasses $4.2B Daily Peak Amid Liquid Staking Expansion",
                summary: "Decentralized exchanges and perpetual venues on Solana posted record 24-hour settlement metrics, driven by automated liquidity vaults and tighter cross-margin spreads.",
                marketImpactSummary: "Rising on-chain DEX fees reinforce SOL network demand despite macro headwinds.",
                sourceName: "Decrypt",
                author: "Liam Gallagher",
                publishedAt: now.addingTimeInterval(-8 * 3600),
                articleURL: "https://decrypt.co",
                imageURL: nil,
                category: .defi,
                sentiment: .bullish,
                relatedCoinSymbols: ["SOL", "JUP", "RAY"],
                readTimeMinutes: 3,
                isBreaking: false
            ),
            NewsArticleModel(
                id: "news-geopolitics-tariffs-risk",
                title: "Trade Tariff Escalation Concerns Weigh on Global Equities and Emerging Market FX",
                summary: "Renewed tariff rhetoric rattled Asian and European equity benchmarks overnight, prompting multi-asset funds to trim risk exposure across both stocks and digital assets.",
                marketImpactSummary: "Global risk-off positioning during trade shocks often causes short-term liquidations in leveraged crypto markets.",
                sourceName: "Wall Street Journal",
                author: "Daniel Cho",
                publishedAt: now.addingTimeInterval(-11 * 3600),
                articleURL: "https://www.wsj.com",
                imageURL: nil,
                category: .macro,
                sentiment: .bearish,
                relatedCoinSymbols: ["BTC", "ETH", "ADA"],
                readTimeMinutes: 5,
                isBreaking: false
            ),
            NewsArticleModel(
                id: "news-eth-rwa-tokenization",
                title: "Tokenized Treasury Funds on Ethereum Cross $3.5B Milestone With Instant Settlement",
                summary: "Institutional money-market wrappers continue migrating on-chain as custodians integrate atomic USDC redemptions and programmable compliance whitelists.",
                marketImpactSummary: "High Treasury yields continue driving real-world asset adoption onto Ethereum settlement rails.",
                sourceName: "The Defiant",
                author: "Camila Russo",
                publishedAt: now.addingTimeInterval(-16 * 3600),
                articleURL: "https://thedefiant.io",
                imageURL: nil,
                category: .defi,
                sentiment: .bullish,
                relatedCoinSymbols: ["ETH", "LINK"],
                readTimeMinutes: 5,
                isBreaking: false
            )
        ]
    }
}
