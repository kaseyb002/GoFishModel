import Foundation

public enum AIEngine {
    public enum Difficulty: String, Equatable, Codable, Sendable, CaseIterable {
        case easy
        case medium
        case hard
    }

    public static func makeMove(
        in round: Round,
        difficulty: Difficulty
    ) -> Round {
        var updatedRound: Round = round

        do {
            switch updatedRound.state {
            case .waitingForPlayerToDrawFromStock(let playerID):
                try updatedRound.drawFromStock(playerID: playerID)

            case .waitingForPlayerToAsk(let playerID):
                guard let playerIndex: Int = updatedRound.playerHands.firstIndex(where: {
                    $0.player.id == playerID
                }) else {
                    return round
                }

                let validTargets: [PlayerHand] = updatedRound.playerHands.filter {
                    $0.player.id != playerID && $0.cards.isEmpty == false
                }

                guard validTargets.isEmpty == false else {
                    return round
                }

                let move: AIMove = chooseMove(
                    round: updatedRound,
                    playerIndex: playerIndex,
                    validTargets: validTargets,
                    difficulty: difficulty
                )

                try updatedRound.askForCards(
                    playerID: playerID,
                    targetPlayerID: move.targetPlayerID,
                    rank: move.rank
                )

            case .roundComplete:
                return round
            }
        } catch {
            return round
        }

        return updatedRound
    }

    // MARK: - Private Types

    private struct AIMove {
        let targetPlayerID: PlayerID
        let rank: Card.Rank
    }

    // MARK: - Move Selection

    private static func chooseMove(
        round: Round,
        playerIndex: Int,
        validTargets: [PlayerHand],
        difficulty: Difficulty
    ) -> AIMove {
        let playerHand: PlayerHand = round.playerHands[playerIndex]

        let ranksInHand: [Card.Rank: Int] = rankCounts(
            cardIDs: playerHand.cards,
            cardsMap: round.cardsMap
        )

        let rank: Card.Rank = chooseRank(
            ranksInHand: ranksInHand,
            round: round,
            playerIndex: playerIndex,
            difficulty: difficulty
        ) ?? ranksInHand.keys.first!

        let target: PlayerHand = chooseTarget(
            validTargets: validTargets,
            rank: rank,
            round: round,
            difficulty: difficulty
        )

        return AIMove(targetPlayerID: target.player.id, rank: rank)
    }

    // MARK: - Rank Selection

    private static func chooseRank(
        ranksInHand: [Card.Rank: Int],
        round: Round,
        playerIndex: Int,
        difficulty: Difficulty
    ) -> Card.Rank? {
        guard ranksInHand.isEmpty == false else { return nil }

        switch difficulty {
        case .easy:
            return ranksInHand.keys.randomElement()

        case .medium:
            let sorted = ranksInHand.sorted { $0.value > $1.value }
            let topCount: Int = sorted.first?.value ?? 0
            let topRanks: [Card.Rank] = sorted.filter { $0.value == topCount }.map { $0.key }
            return topRanks.randomElement()

        case .hard:
            let sorted = ranksInHand.sorted { $0.value > $1.value }
            let topCount: Int = sorted.first?.value ?? 0
            let topRanks: [Card.Rank] = sorted.filter { $0.value == topCount }.map { $0.key }

            let opponentAskedRanks: Set<Card.Rank> = recentlyAskedRanks(
                in: round,
                excludingPlayer: round.playerHands[playerIndex].player.id
            )

            for rank in topRanks {
                if opponentAskedRanks.contains(rank) {
                    return rank
                }
            }

            return topRanks.randomElement()
        }
    }

    // MARK: - Target Selection

    private static func chooseTarget(
        validTargets: [PlayerHand],
        rank: Card.Rank,
        round: Round,
        difficulty: Difficulty
    ) -> PlayerHand {
        switch difficulty {
        case .easy:
            return validTargets.randomElement()!

        case .medium:
            return validTargets.max(by: { $0.cards.count < $1.cards.count }) ?? validTargets[0]

        case .hard:
            let suspectedHolders: Set<PlayerID> = playersWhoAskedForRank(rank, in: round)

            for target in validTargets {
                if suspectedHolders.contains(target.player.id) {
                    return target
                }
            }

            return validTargets.max(by: { $0.cards.count < $1.cards.count }) ?? validTargets[0]
        }
    }

    // MARK: - Helpers

    private static func rankCounts(
        cardIDs: [CardID],
        cardsMap: [CardID: Card]
    ) -> [Card.Rank: Int] {
        var counts: [Card.Rank: Int] = [:]
        for cardID in cardIDs {
            guard let card: Card = cardsMap[cardID] else { continue }
            counts[card.rank, default: 0] += 1
        }
        return counts
    }

    private static func recentlyAskedRanks(
        in round: Round,
        excludingPlayer playerID: PlayerID
    ) -> Set<Card.Rank> {
        var ranks: Set<Card.Rank> = []
        let recentActions: ArraySlice<Round.Log.PlayerAction> = round.log.actions.suffix(20)

        for action in recentActions {
            guard action.playerID != playerID else { continue }
            switch action.decision {
            case .askAndReceived(_, let rank, _):
                ranks.insert(rank)

            case .goFish(_, let rank, _, _):
                ranks.insert(rank)

            case .goFishStockEmpty(_, let rank):
                ranks.insert(rank)

            case .formedBook, .drawFromStock:
                break
            }
        }

        return ranks
    }

    private static func playersWhoAskedForRank(
        _ rank: Card.Rank,
        in round: Round
    ) -> Set<PlayerID> {
        var players: Set<PlayerID> = []
        let recentActions: ArraySlice<Round.Log.PlayerAction> = round.log.actions.suffix(30)

        for action in recentActions {
            switch action.decision {
            case .askAndReceived(_, let askedRank, _) where askedRank == rank:
                players.insert(action.playerID)

            case .goFish(_, let askedRank, _, _) where askedRank == rank:
                players.insert(action.playerID)

            case .goFishStockEmpty(_, let askedRank) where askedRank == rank:
                players.insert(action.playerID)

            default:
                break
            }
        }

        return players
    }
}
