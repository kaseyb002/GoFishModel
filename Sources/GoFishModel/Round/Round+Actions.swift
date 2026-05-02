import Foundation

extension Round {
    public enum AskResult: Equatable, Codable, Sendable {
        case caughtFish(cardIDs: [CardID])
        case goFish(drewCardID: CardID?, caught: Bool)
    }

    @discardableResult
    public mutating func askForCards(
        playerID: PlayerID,
        targetPlayerID: PlayerID,
        rank: Card.Rank
    ) throws -> AskResult {
        guard case .waitingForPlayerToAsk(let currentPlayerID) = state else {
            throw GoFishError.notPlayersTurn
        }
        guard playerID == currentPlayerID else {
            throw GoFishError.notPlayersTurn
        }
        guard let askingIndex: Int = playerHands.firstIndex(where: { $0.player.id == playerID }) else {
            throw GoFishError.playerNotFound
        }
        guard let targetIndex: Int = playerHands.firstIndex(where: { $0.player.id == targetPlayerID }) else {
            throw GoFishError.playerNotFound
        }
        guard playerID != targetPlayerID else {
            throw GoFishError.cannotAskSelf
        }
        guard playerHands[targetIndex].cards.isEmpty == false else {
            throw GoFishError.targetPlayerHasNoCards
        }
        guard playerHands[askingIndex].cards.contains(where: { cardID in
            cardsMap[cardID]?.rank == rank
        }) else {
            throw GoFishError.mustHaveCardOfRequestedRank
        }

        let targetCardIDs: [CardID] = playerHands[targetIndex].cards.filter { cardID in
            cardsMap[cardID]?.rank == rank
        }

        if targetCardIDs.isEmpty == false {
            for cardID in targetCardIDs {
                playerHands[targetIndex].cards.removeAll { $0 == cardID }
                playerHands[askingIndex].cards.append(cardID)
            }

            log.addAction(.init(
                playerID: playerID,
                decision: .askAndReceived(
                    targetPlayerID: targetPlayerID,
                    rank: rank,
                    cardIDs: targetCardIDs
                )
            ))

            formBooks(playerIndex: askingIndex)

            if isRoundComplete() {
                endRound()
                return .caughtFish(cardIDs: targetCardIDs)
            }

            setStateForPlayer(at: askingIndex)
            return .caughtFish(cardIDs: targetCardIDs)
        } else {
            guard stock.isEmpty == false else {
                log.addAction(.init(
                    playerID: playerID,
                    decision: .goFishStockEmpty(
                        targetPlayerID: targetPlayerID,
                        rank: rank
                    )
                ))

                advanceToNextPlayer(from: askingIndex)
                return .goFish(drewCardID: nil, caught: false)
            }

            let drawnCardID: CardID = stock.removeLast()
            playerHands[askingIndex].cards.append(drawnCardID)
            let drewMatchingCard: Bool = cardsMap[drawnCardID]?.rank == rank

            log.addAction(.init(
                playerID: playerID,
                decision: .goFish(
                    targetPlayerID: targetPlayerID,
                    rank: rank,
                    drewCardID: drawnCardID,
                    caught: drewMatchingCard
                )
            ))

            formBooks(playerIndex: askingIndex)

            if isRoundComplete() {
                endRound()
                return .goFish(drewCardID: drawnCardID, caught: drewMatchingCard)
            }

            if drewMatchingCard {
                setStateForPlayer(at: askingIndex)
            } else {
                advanceToNextPlayer(from: askingIndex)
            }

            return .goFish(drewCardID: drawnCardID, caught: drewMatchingCard)
        }
    }

    @discardableResult
    public mutating func drawFromStock(
        playerID: PlayerID
    ) throws -> CardID {
        guard case .waitingForPlayerToDrawFromStock(let currentPlayerID) = state else {
            throw GoFishError.playerHandNotEmpty
        }
        guard playerID == currentPlayerID else {
            throw GoFishError.notPlayersTurn
        }
        guard let playerIndex: Int = playerHands.firstIndex(where: { $0.player.id == playerID }) else {
            throw GoFishError.playerNotFound
        }
        guard stock.isEmpty == false else {
            throw GoFishError.cannotDrawFromEmptyStock
        }

        let drawnCardID: CardID = stock.removeLast()
        playerHands[playerIndex].cards.append(drawnCardID)

        log.addAction(.init(
            playerID: playerID,
            decision: .drawFromStock(cardID: drawnCardID)
        ))

        let hasValidTargets: Bool = playerHands.contains {
            $0.player.id != playerID && $0.cards.isEmpty == false
        }

        if hasValidTargets {
            state = .waitingForPlayerToAsk(playerId: playerID)
        } else {
            endRound()
        }

        return drawnCardID
    }

    // MARK: - Internal Helpers

    internal mutating func formBooks(playerIndex: Int) {
        var rankCounts: [Card.Rank: [CardID]] = [:]

        for cardID in playerHands[playerIndex].cards {
            guard let card: Card = cardsMap[cardID] else { continue }
            rankCounts[card.rank, default: []].append(cardID)
        }

        for (rank, cardIDs) in rankCounts where cardIDs.count == 4 {
            let book: Book = .init(rank: rank, cards: cardIDs)
            playerHands[playerIndex].books.append(book)
            for cardID in cardIDs {
                playerHands[playerIndex].cards.removeAll { $0 == cardID }
            }

            log.addAction(.init(
                playerID: playerHands[playerIndex].player.id,
                decision: .formedBook(rank: rank, cardIDs: cardIDs)
            ))
        }
    }

    internal mutating func setStateForPlayer(at index: Int) {
        let hasCards: Bool = playerHands[index].cards.isEmpty == false
        let hasStock: Bool = stock.isEmpty == false
        let hasValidTargets: Bool = playerHands.contains {
            $0.player.id != playerHands[index].player.id && $0.cards.isEmpty == false
        }

        if hasCards && (hasValidTargets || hasStock) {
            state = .waitingForPlayerToAsk(playerId: playerHands[index].player.id)
        } else if !hasCards && hasStock {
            state = .waitingForPlayerToDrawFromStock(playerId: playerHands[index].player.id)
        } else if !hasCards && !hasStock {
            advanceToNextPlayer(from: index)
        } else {
            endRound()
        }
    }

    internal mutating func advanceToNextPlayer(from currentIndex: Int) {
        let playerCount: Int = playerHands.count
        var nextIndex: Int = (currentIndex + 1) % playerCount
        var attempts: Int = 0

        while attempts < playerCount {
            let hasCards: Bool = playerHands[nextIndex].cards.isEmpty == false
            let hasStock: Bool = stock.isEmpty == false
            let hasValidTargets: Bool = playerHands.contains {
                $0.player.id != playerHands[nextIndex].player.id && $0.cards.isEmpty == false
            }

            if hasCards && (hasValidTargets || hasStock) {
                state = .waitingForPlayerToAsk(playerId: playerHands[nextIndex].player.id)
                return
            } else if !hasCards && hasStock {
                state = .waitingForPlayerToDrawFromStock(playerId: playerHands[nextIndex].player.id)
                return
            }

            nextIndex = (nextIndex + 1) % playerCount
            attempts += 1
        }

        endRound()
    }

    internal func isRoundComplete() -> Bool {
        let totalBooks: Int = playerHands.reduce(0) { $0 + $1.books.count }
        return totalBooks == 13
    }

    internal mutating func endRound() {
        state = .roundComplete
        ended = Date()
    }
}
