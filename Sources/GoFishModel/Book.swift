import Foundation

public typealias BookID = String

public struct Book: Equatable, Codable, Sendable, Identifiable {
    public let id: BookID
    public let rank: Card.Rank
    public let cards: [CardID]

    public init(
        id: BookID = UUID().uuidString,
        rank: Card.Rank,
        cards: [CardID]
    ) {
        self.id = id
        self.rank = rank
        self.cards = cards
    }

    public static func fake(
        id: BookID = UUID().uuidString,
        rank: Card.Rank = Card.Rank.allCases.randomElement()!,
        cards: [CardID] = [0, 1, 2, 3]
    ) -> Book {
        .init(id: id, rank: rank, cards: cards)
    }
}
