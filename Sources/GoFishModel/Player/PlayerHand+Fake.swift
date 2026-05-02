import Foundation

extension PlayerHand {
    public static func fake(
        player: Player = .fake(),
        cards: [CardID] = .randomSet(of: 5),
        books: [Book] = []
    ) -> PlayerHand {
        .init(
            player: player,
            cards: cards,
            books: books
        )
    }
}
