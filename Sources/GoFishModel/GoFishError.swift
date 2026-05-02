import Foundation

public enum GoFishError: Error, Equatable, Sendable {
    case notEnoughPlayers
    case tooManyPlayers
    case notPlayersTurn
    case playerNotFound
    case cannotAskSelf
    case mustHaveCardOfRequestedRank
    case cannotDrawFromEmptyStock
    case playerHandNotEmpty
    case roundAlreadyComplete
    case targetPlayerHasNoCards
}
