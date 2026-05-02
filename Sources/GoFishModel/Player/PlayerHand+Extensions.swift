import Foundation

extension PlayerHand {
    public var bookCount: Int {
        books.count
    }

    public func logValue(cardsMap: [CardID: Card]) -> String {
        let resolvedCards: [Card] = cardsMap.findCards(byIDs: cards)
        return """
        \(player.name) (\(player.id))
        Cards (\(cards.count)): \(resolvedCards.logValue)
        Books (\(books.count)): \(books.map { $0.rank.displayableName }.joined(separator: ", "))
        """
    }
}

extension [PlayerHand] {
    public func logValue(cardsMap: [CardID: Card]) -> String {
        var text = ""
        for playerHand in self {
            text += playerHand.logValue(cardsMap: cardsMap)
            text += "\n\n"
        }
        return text
    }
}
