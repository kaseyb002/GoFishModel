import Foundation

extension Round {
    public static let minPlayers: Int = 2
    public static let maxPlayers: Int = 6

    public init(
        id: String = UUID().uuidString,
        started: Date = .init(),
        cookedDeck: [Card]? = nil,
        players: [Player]
    ) throws {
        guard players.count >= Self.minPlayers else {
            throw GoFishError.notEnoughPlayers
        }
        guard players.count <= Self.maxPlayers else {
            throw GoFishError.tooManyPlayers
        }

        self.id = id
        self.started = started

        var deck: [Card] = cookedDeck ?? [Card].standardDeck().shuffled()
        self.cardsMap = Dictionary(uniqueKeysWithValues: deck.map { ($0.id, $0) })

        let cardsPerPlayer: Int = players.count <= 3 ? 7 : 5

        self.playerHands = Self.dealCards(
            to: players,
            cardsPerPlayer: cardsPerPlayer,
            deck: &deck
        )

        self.stock = deck.map(\.id)
        self.state = .waitingForPlayerToAsk(playerId: players.first!.id)

        for index in playerHands.indices {
            formBooks(playerIndex: index)
        }

        updateStateForCurrentPlayer()
    }

    private static func dealCards(
        to players: [Player],
        cardsPerPlayer: Int,
        deck: inout [Card]
    ) -> [PlayerHand] {
        var playerCards: [[CardID]] = Array(repeating: [], count: players.count)

        for _ in 0..<cardsPerPlayer {
            for playerIndex in 0..<players.count {
                let card: Card = deck.removeLast()
                playerCards[playerIndex].append(card.id)
            }
        }

        return players.enumerated().map { index, player in
            PlayerHand(
                player: player,
                cards: playerCards[index],
                books: []
            )
        }
    }

    private mutating func updateStateForCurrentPlayer() {
        guard let index = currentPlayerHandIndex else { return }
        setStateForPlayer(at: index)
    }
}
