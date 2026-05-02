import Foundation

public struct PlayerHand: Equatable, Codable, Sendable {
    public var player: Player
    public var cards: [CardID]
    public var books: [Book]

    public init(
        player: Player,
        cards: [CardID],
        books: [Book]
    ) {
        self.player = player
        self.cards = cards
        self.books = books
    }
}
