import Foundation

extension Round {
    public var currentPlayerHandIndex: Int? {
        switch state {
        case .waitingForPlayerToAsk(let playerID):
            return playerHands.firstIndex(where: { $0.player.id == playerID })

        case .waitingForPlayerToDrawFromStock(let playerID):
            return playerHands.firstIndex(where: { $0.player.id == playerID })

        case .roundComplete:
            return nil
        }
    }

    public var currentPlayerHand: PlayerHand? {
        guard let currentPlayerHandIndex else {
            return nil
        }
        return playerHands[currentPlayerHandIndex]
    }

    public var totalBooksCompleted: Int {
        playerHands.reduce(0) { $0 + $1.books.count }
    }

    public var logValue: String {
        """
        State: \(state.logValue)
        Stock remaining: \(stock.count)
        Total books: \(totalBooksCompleted)/13
        Current player: \(currentPlayerHand?.player.name ?? "None")

        \(playerHands.logValue(cardsMap: cardsMap))
        """
    }
}
