import Foundation

public typealias CardID = Int

public struct Card: Equatable, Codable, Sendable, Identifiable {
    public let id: CardID
    public let rank: Rank
    public let suit: Suit

    public init(
        id: CardID,
        rank: Rank,
        suit: Suit
    ) {
        self.id = id
        self.rank = rank
        self.suit = suit
    }
}
