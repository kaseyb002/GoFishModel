import Foundation

public struct Round: Equatable, Codable, Sendable {
    // MARK: - Initialized Properties
    public let id: String
    public let started: Date

    // MARK: - Round Progression
    public internal(set) var state: State
    public internal(set) var cardsMap: [CardID: Card]
    public internal(set) var stock: [CardID]
    public internal(set) var playerHands: [PlayerHand]

    // MARK: - Results
    public internal(set) var log: Log = .init()
    public internal(set) var ended: Date?

    public enum State: Equatable, Codable, Sendable {
        case waitingForPlayerToAsk(playerId: PlayerID)
        case waitingForPlayerToDrawFromStock(playerId: PlayerID)
        case roundComplete

        public var logValue: String {
            switch self {
            case .waitingForPlayerToAsk(let playerID):
                "Waiting for player \(playerID) to ask"

            case .waitingForPlayerToDrawFromStock(let playerID):
                "Waiting for player \(playerID) to draw from stock"

            case .roundComplete:
                "Round complete"
            }
        }
    }
}
