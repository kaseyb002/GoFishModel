import Foundation

extension Card {
    public var debugDescription: String {
        "\(rank.shortDisplayValue)\(suit.emoji)"
    }
}

extension [Card] {
    public static func standardDeck() -> [Card] {
        var cards: [Card] = []
        for suit in Card.Suit.allCases {
            for rank in Card.Rank.allCases {
                cards.append(Card(id: 0, rank: rank, suit: suit))
            }
        }
        // Shuffle IDs separately to prevent card ID from revealing card value
        let shuffledIDs: [Int] = Array<Int>(0..<cards.count).shuffled()
        return zip(cards, shuffledIDs).map { card, id in
            Card(id: id, rank: card.rank, suit: card.suit)
        }
    }

    public var logValue: String {
        map { $0.debugDescription }.joined(separator: ", ")
    }
}

extension [CardID] {
    public static func randomSet(of count: Int) -> [CardID] {
        Array(0..<count)
    }
}

extension [CardID: Card] {
    public func findCards(byIDs cardIDs: [CardID]) -> [Card] {
        cardIDs.compactMap { self[$0] }
    }
}
