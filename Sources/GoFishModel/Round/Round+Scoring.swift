import Foundation

extension Round {
    public struct Results: Equatable, Codable, Sendable {
        public let rankings: [PlayerResult]

        public struct PlayerResult: Equatable, Codable, Sendable, Identifiable {
            public let player: Player
            public let bookCount: Int
            public let books: [Book]

            public var id: PlayerID { player.id }
        }
    }

    public var results: Results? {
        guard case .roundComplete = state else {
            return nil
        }

        let rankings: [Results.PlayerResult] = playerHands
            .map { playerHand in
                Results.PlayerResult(
                    player: playerHand.player,
                    bookCount: playerHand.books.count,
                    books: playerHand.books
                )
            }
            .sorted { $0.bookCount > $1.bookCount }

        return Results(rankings: rankings)
    }

    public var winner: Player? {
        results?.rankings.first?.player
    }
}
