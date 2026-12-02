//
//  SavedNewsDataService.swift
//  CoinPilot
//
//  Created by Antigravity on 02/12/2026.
//

import Foundation
import CoreData

@MainActor
final class SavedNewsDataService {
    
    private let container: NSPersistentContainer
    private let containerName: String = "PortfolioContainer"
    private let entityName: String = "SavedNewsEntity"
    
    private(set) var savedEntities: [SavedNewsEntity] = []
    
    init() {
        container = NSPersistentContainer(name: containerName)
        container.loadPersistentStores { _, error in
            if let error = error {
                print("Error loading Core Data for Saved News: \(error.localizedDescription)")
            }
        }
        container.viewContext.automaticallyMergesChangesFromParent = true
        reloadSavedEntities()
    }
    
    // MARK: - Public API
    
    var savedArticles: [NewsArticleModel] {
        savedEntities.compactMap { Self.mapToModel($0) }
    }
    
    var savedArticleIDs: Set<String> {
        Set(savedEntities.compactMap { $0.id })
    }
    
    func isSaved(id: String) -> Bool {
        savedEntities.contains(where: { $0.id == id })
    }
    
    func toggleSave(article: NewsArticleModel) {
        if let existing = savedEntities.first(where: { $0.id == article.id }) {
            delete(entity: existing)
        } else {
            add(article: article)
        }
    }
    
    func removeSaved(articleID: String) {
        if let existing = savedEntities.first(where: { $0.id == articleID }) {
            delete(entity: existing)
        }
    }
    
    func reloadSavedEntities() {
        let request = NSFetchRequest<SavedNewsEntity>(entityName: entityName)
        request.sortDescriptors = [NSSortDescriptor(keyPath: \SavedNewsEntity.savedAt, ascending: false)]
        do {
            savedEntities = try container.viewContext.fetch(request)
        } catch {
            print("Error fetching SavedNewsEntity: \(error.localizedDescription)")
        }
    }
    
    // MARK: - Private CoreData Operations
    
    private func add(article: NewsArticleModel) {
        let entity = SavedNewsEntity(context: container.viewContext)
        entity.id = article.id
        entity.title = article.title
        entity.summary = article.summary
        entity.marketImpactSummary = article.marketImpactSummary
        entity.sourceName = article.sourceName
        entity.author = article.author
        entity.publishedAt = article.publishedAt
        entity.articleURL = article.articleURL
        entity.imageURL = article.imageURL
        entity.categoryRaw = article.category.rawValue
        entity.sentimentRaw = article.sentiment.rawValue
        entity.relatedCoinSymbols = article.relatedCoinSymbols.joined(separator: ",")
        entity.readTimeMinutes = Int16(article.readTimeMinutes)
        entity.isBreaking = article.isBreaking
        entity.savedAt = Date()
        
        applyChanges()
    }
    
    private func delete(entity: SavedNewsEntity) {
        container.viewContext.delete(entity)
        applyChanges()
    }
    
    private func save() {
        guard container.viewContext.hasChanges else { return }
        do {
            try container.viewContext.save()
        } catch {
            print("Error saving SavedNewsEntity to Core Data: \(error.localizedDescription)")
        }
    }
    
    private func applyChanges() {
        save()
        reloadSavedEntities()
    }
    
    // MARK: - Mapping
    
    private static func mapToModel(_ entity: SavedNewsEntity) -> NewsArticleModel? {
        guard
            let id = entity.id,
            let title = entity.title,
            let summary = entity.summary,
            let sourceName = entity.sourceName,
            let articleURL = entity.articleURL
        else {
            return nil
        }
        
        let category = NewsCategory(rawValue: entity.categoryRaw ?? "") ?? .defi
        let sentiment = NewsSentiment(rawValue: entity.sentimentRaw ?? "") ?? .neutral
        let symbols = (entity.relatedCoinSymbols ?? "")
            .split(separator: ",")
            .map { String($0).trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        
        return NewsArticleModel(
            id: id,
            title: title,
            summary: summary,
            marketImpactSummary: entity.marketImpactSummary,
            sourceName: sourceName,
            author: entity.author,
            publishedAt: entity.publishedAt ?? entity.savedAt ?? Date(),
            articleURL: articleURL,
            imageURL: entity.imageURL,
            category: category,
            sentiment: sentiment,
            relatedCoinSymbols: symbols,
            readTimeMinutes: max(1, Int(entity.readTimeMinutes)),
            isBreaking: entity.isBreaking
        )
    }
}
