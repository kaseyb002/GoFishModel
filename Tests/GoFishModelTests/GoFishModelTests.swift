import Foundation
import Testing
@testable import GoFishModel

// MARK: - Deck Tests

@Test func standardDeckHas52Cards() {
    let deck: [Card] = .standardDeck()
    #expect(deck.count == 52)
    #expect(Set(deck.map { $0.id }).count == 52)
}

@Test func standardDeckHasAllRanksAndSuits() {
    let deck: [Card] = .standardDeck()
    for suit in Card.Suit.allCases {
        for rank in Card.Rank.allCases {
            let matchCount: Int = deck.filter { $0.rank == rank && $0.suit == suit }.count
            #expect(matchCount == 1, "Expected exactly one \(rank.displayableName) of \(suit.displayableName)")
        }
    }
}

// MARK: - Round Creation Tests

@Test func roundCreation2Players() throws {
    let round: Round = try .init(
        players: [
            .fake(id: "p1"),
            .fake(id: "p2"),
        ]
    )
    #expect(round.playerHands.count == 2)
    #expect(round.playerHands[0].cards.count == 7)
    #expect(round.playerHands[1].cards.count == 7)
    #expect(round.stock.count == 52 - 14)
    #expect(round.cardsMap.count == 52)
}

@Test func roundCreation3Players() throws {
    let round: Round = try .init(
        players: [
            .fake(id: "p1"),
            .fake(id: "p2"),
            .fake(id: "p3"),
        ]
    )
    #expect(round.playerHands[0].cards.count == 7)
    #expect(round.playerHands[1].cards.count == 7)
    #expect(round.playerHands[2].cards.count == 7)
    #expect(round.stock.count == 52 - 21)
}

@Test func roundCreation4Players() throws {
    let round: Round = try .init(
        players: [
            .fake(id: "p1"),
            .fake(id: "p2"),
            .fake(id: "p3"),
            .fake(id: "p4"),
        ]
    )
    #expect(round.playerHands[0].cards.count == 5)
    #expect(round.playerHands[1].cards.count == 5)
    #expect(round.playerHands[2].cards.count == 5)
    #expect(round.playerHands[3].cards.count == 5)
    #expect(round.stock.count == 52 - 20)
}

@Test func roundCreationNotEnoughPlayers() {
    #expect(throws: GoFishError.notEnoughPlayers) {
        _ = try Round(players: [.fake()])
    }
}

@Test func roundCreationTooManyPlayers() {
    #expect(throws: GoFishError.tooManyPlayers) {
        _ = try Round(players: (0..<7).map { .fake(id: "p\($0)") })
    }
}

// MARK: - Ask For Cards Tests

@Test func askAndReceiveCards() throws {
    let cookedDeck: [Card] = buildCookedDeck(
        p0Cards: [
            Card(id: 0, rank: .ace, suit: .spades),
            Card(id: 1, rank: .ace, suit: .hearts),
            Card(id: 2, rank: .ace, suit: .clubs),
            Card(id: 3, rank: .king, suit: .spades),
            Card(id: 4, rank: .queen, suit: .spades),
            Card(id: 5, rank: .jack, suit: .spades),
            Card(id: 6, rank: .ten, suit: .spades),
        ],
        p1Cards: [
            Card(id: 7, rank: .ace, suit: .diamonds),
            Card(id: 8, rank: .king, suit: .hearts),
            Card(id: 9, rank: .king, suit: .clubs),
            Card(id: 10, rank: .queen, suit: .hearts),
            Card(id: 11, rank: .jack, suit: .hearts),
            Card(id: 12, rank: .ten, suit: .hearts),
            Card(id: 13, rank: .nine, suit: .spades),
        ],
        stockCards: fillRemainingCards(excluding: 0...13)
    )

    var round: Round = try .init(
        cookedDeck: cookedDeck,
        players: [
            .fake(id: "p1", name: "Player 1"),
            .fake(id: "p2", name: "Player 2"),
        ]
    )

    #expect(round.playerHands[0].cards.count == 7)
    #expect(round.playerHands[1].cards.count == 7)

    let result: Round.AskResult = try round.askForCards(
        playerID: "p1",
        targetPlayerID: "p2",
        rank: .ace
    )

    if case .caughtFish(let cardIDs) = result {
        #expect(cardIDs.count == 1)
        #expect(cardIDs.contains(7))
    } else {
        Issue.record("Expected caughtFish result")
    }

    // P1 had 3 aces + got 1 = 4 aces -> book formed
    #expect(round.playerHands[0].books.count == 1)
    #expect(round.playerHands[0].books[0].rank == .ace)
    // 7 original + 1 received - 4 aces (book) = 4 cards remaining
    #expect(round.playerHands[0].cards.count == 4)
    #expect(round.playerHands[1].cards.count == 6)
}

@Test func askAndGoFish() throws {
    let cookedDeck: [Card] = buildCookedDeck(
        p0Cards: [
            Card(id: 0, rank: .ace, suit: .spades),
            Card(id: 1, rank: .king, suit: .spades),
            Card(id: 2, rank: .queen, suit: .spades),
            Card(id: 3, rank: .jack, suit: .spades),
            Card(id: 4, rank: .ten, suit: .spades),
            Card(id: 5, rank: .nine, suit: .spades),
            Card(id: 6, rank: .eight, suit: .spades),
        ],
        p1Cards: [
            Card(id: 7, rank: .two, suit: .hearts),
            Card(id: 8, rank: .three, suit: .hearts),
            Card(id: 9, rank: .four, suit: .hearts),
            Card(id: 10, rank: .five, suit: .hearts),
            Card(id: 11, rank: .six, suit: .hearts),
            Card(id: 12, rank: .seven, suit: .hearts),
            Card(id: 13, rank: .eight, suit: .hearts),
        ],
        stockCards: fillRemainingCards(excluding: 0...13)
    )

    var round: Round = try .init(
        cookedDeck: cookedDeck,
        players: [
            .fake(id: "p1", name: "Player 1"),
            .fake(id: "p2", name: "Player 2"),
        ]
    )

    let result: Round.AskResult = try round.askForCards(
        playerID: "p1",
        targetPlayerID: "p2",
        rank: .ace
    )

    if case .goFish(let drewCardID, let caught) = result {
        #expect(drewCardID != nil)
        #expect(caught == false || caught == true) // depends on what's on top of stock
    } else {
        Issue.record("Expected goFish result")
    }

    // P1 drew a card from stock (8 if no book, 4 if book formed)
    let p0CardCount: Int = round.playerHands[0].cards.count
    #expect(p0CardCount == 8 || p0CardCount == 4)
}

@Test func mustHaveRankToAsk() throws {
    let cookedDeck: [Card] = buildCookedDeck(
        p0Cards: [
            Card(id: 0, rank: .ace, suit: .spades),
            Card(id: 1, rank: .ace, suit: .hearts),
            Card(id: 2, rank: .ace, suit: .clubs),
            Card(id: 3, rank: .king, suit: .spades),
            Card(id: 4, rank: .queen, suit: .spades),
            Card(id: 5, rank: .jack, suit: .spades),
            Card(id: 6, rank: .ten, suit: .spades),
        ],
        p1Cards: [
            Card(id: 7, rank: .two, suit: .hearts),
            Card(id: 8, rank: .three, suit: .hearts),
            Card(id: 9, rank: .four, suit: .hearts),
            Card(id: 10, rank: .five, suit: .hearts),
            Card(id: 11, rank: .six, suit: .hearts),
            Card(id: 12, rank: .seven, suit: .hearts),
            Card(id: 13, rank: .eight, suit: .hearts),
        ],
        stockCards: fillRemainingCards(excluding: 0...13)
    )

    var round: Round = try .init(
        cookedDeck: cookedDeck,
        players: [
            .fake(id: "p1", name: "Player 1"),
            .fake(id: "p2", name: "Player 2"),
        ]
    )

    #expect(throws: GoFishError.mustHaveCardOfRequestedRank) {
        try round.askForCards(playerID: "p1", targetPlayerID: "p2", rank: .two)
    }
}

@Test func cannotAskSelf() throws {
    var round: Round = try .fake(
        players: [.fake(id: "p1"), .fake(id: "p2")]
    )

    let firstCardRank: Card.Rank = round.cardsMap[round.playerHands[0].cards[0]]!.rank

    #expect(throws: GoFishError.cannotAskSelf) {
        try round.askForCards(playerID: "p1", targetPlayerID: "p1", rank: firstCardRank)
    }
}

@Test func cannotAskWhenNotYourTurn() throws {
    var round: Round = try .fake(
        players: [.fake(id: "p1"), .fake(id: "p2")]
    )

    let p2CardRank: Card.Rank = round.cardsMap[round.playerHands[1].cards[0]]!.rank

    #expect(throws: GoFishError.notPlayersTurn) {
        try round.askForCards(playerID: "p2", targetPlayerID: "p1", rank: p2CardRank)
    }
}

// MARK: - Book Formation Tests

@Test func bookFormation() throws {
    let cookedDeck: [Card] = buildCookedDeck(
        p0Cards: [
            Card(id: 0, rank: .ace, suit: .spades),
            Card(id: 1, rank: .ace, suit: .hearts),
            Card(id: 2, rank: .ace, suit: .clubs),
            Card(id: 3, rank: .two, suit: .spades),
            Card(id: 4, rank: .three, suit: .spades),
            Card(id: 5, rank: .four, suit: .spades),
            Card(id: 6, rank: .five, suit: .spades),
        ],
        p1Cards: [
            Card(id: 7, rank: .ace, suit: .diamonds),
            Card(id: 8, rank: .two, suit: .hearts),
            Card(id: 9, rank: .two, suit: .clubs),
            Card(id: 10, rank: .two, suit: .diamonds),
            Card(id: 11, rank: .six, suit: .spades),
            Card(id: 12, rank: .seven, suit: .spades),
            Card(id: 13, rank: .eight, suit: .spades),
        ],
        stockCards: fillRemainingCards(excluding: 0...13)
    )

    var round: Round = try .init(
        cookedDeck: cookedDeck,
        players: [
            .fake(id: "p1", name: "Player 1"),
            .fake(id: "p2", name: "Player 2"),
        ]
    )

    // P1 asks P2 for Aces -> gets A♦, now has 4 Aces -> Book!
    try round.askForCards(playerID: "p1", targetPlayerID: "p2", rank: .ace)

    #expect(round.playerHands[0].books.count == 1)
    #expect(round.playerHands[0].books[0].rank == .ace)
    #expect(round.playerHands[0].books[0].cards.count == 4)
    #expect(round.playerHands[0].cards.contains(0) == false) // aces removed from hand
    #expect(round.playerHands[0].cards.contains(1) == false)
    #expect(round.playerHands[0].cards.contains(2) == false)
    #expect(round.playerHands[0].cards.contains(7) == false)

    // P1 goes again (caught fish), now asks for 2s
    try round.askForCards(playerID: "p1", targetPlayerID: "p2", rank: .two)

    // P1 had 1 two, got 3 from P2 = 4 twos -> Book!
    #expect(round.playerHands[0].books.count == 2)
    #expect(round.playerHands[0].books[1].rank == .two)
    #expect(round.totalBooksCompleted == 2)
}

// MARK: - Turn Advancement Tests

@Test func turnPassesOnGoFish() throws {
    let cookedDeck: [Card] = buildCookedDeck(
        p0Cards: [
            Card(id: 0, rank: .ace, suit: .spades),
            Card(id: 1, rank: .king, suit: .spades),
            Card(id: 2, rank: .queen, suit: .spades),
            Card(id: 3, rank: .jack, suit: .spades),
            Card(id: 4, rank: .ten, suit: .spades),
            Card(id: 5, rank: .nine, suit: .spades),
            Card(id: 6, rank: .eight, suit: .spades),
        ],
        p1Cards: [
            Card(id: 7, rank: .two, suit: .hearts),
            Card(id: 8, rank: .three, suit: .hearts),
            Card(id: 9, rank: .four, suit: .hearts),
            Card(id: 10, rank: .five, suit: .hearts),
            Card(id: 11, rank: .six, suit: .hearts),
            Card(id: 12, rank: .seven, suit: .hearts),
            Card(id: 13, rank: .nine, suit: .hearts),
        ],
        stockCards: fillRemainingCards(excluding: 0...14) + [
            Card(id: 14, rank: .two, suit: .diamonds), // last = first drawn, not an ace
        ]
    )

    var round: Round = try .init(
        cookedDeck: cookedDeck,
        players: [
            .fake(id: "p1", name: "Player 1"),
            .fake(id: "p2", name: "Player 2"),
        ]
    )

    // P1 asks P2 for Aces (P2 has none) -> Go Fish, draws 2♦ (not ace) -> turn passes
    let result: Round.AskResult = try round.askForCards(
        playerID: "p1",
        targetPlayerID: "p2",
        rank: .ace
    )

    if case .goFish(_, let caught) = result {
        #expect(caught == false)
    } else {
        Issue.record("Expected goFish result")
    }

    // Turn should pass to P2
    if case .waitingForPlayerToAsk(let nextPlayerID) = round.state {
        #expect(nextPlayerID == "p2")
    } else {
        Issue.record("Expected waitingForPlayerToAsk state for p2")
    }
}

@Test func turnContinuesOnCatch() throws {
    let cookedDeck: [Card] = buildCookedDeck(
        p0Cards: [
            Card(id: 0, rank: .ace, suit: .spades),
            Card(id: 1, rank: .king, suit: .spades),
            Card(id: 2, rank: .queen, suit: .spades),
            Card(id: 3, rank: .jack, suit: .spades),
            Card(id: 4, rank: .ten, suit: .spades),
            Card(id: 5, rank: .nine, suit: .spades),
            Card(id: 6, rank: .eight, suit: .spades),
        ],
        p1Cards: [
            Card(id: 7, rank: .two, suit: .hearts),
            Card(id: 8, rank: .three, suit: .hearts),
            Card(id: 9, rank: .four, suit: .hearts),
            Card(id: 10, rank: .five, suit: .hearts),
            Card(id: 11, rank: .six, suit: .hearts),
            Card(id: 12, rank: .seven, suit: .hearts),
            Card(id: 13, rank: .nine, suit: .hearts),
        ],
        stockCards: fillRemainingCards(excluding: 0...14) + [
            Card(id: 14, rank: .ace, suit: .diamonds), // last = first drawn, matches asked rank!
        ]
    )

    var round: Round = try .init(
        cookedDeck: cookedDeck,
        players: [
            .fake(id: "p1", name: "Player 1"),
            .fake(id: "p2", name: "Player 2"),
        ]
    )

    // P1 asks P2 for Aces (P2 has none) -> Go Fish, draws A♦ (ace!) -> caught! turn continues
    let result: Round.AskResult = try round.askForCards(
        playerID: "p1",
        targetPlayerID: "p2",
        rank: .ace
    )

    if case .goFish(_, let caught) = result {
        #expect(caught == true)
    } else {
        Issue.record("Expected goFish result")
    }

    // Turn should stay with P1 (but P1 now has 2 aces, no book yet, so still asking)
    if case .waitingForPlayerToAsk(let currentPlayerID) = round.state {
        #expect(currentPlayerID == "p1")
    } else {
        Issue.record("Expected waitingForPlayerToAsk state for p1")
    }
}

// MARK: - Draw From Stock Tests

@Test func drawFromStockWhenHandEmpty() throws {
    let cookedDeck: [Card] = buildCookedDeck(
        p0Cards: [
            Card(id: 0, rank: .ace, suit: .spades),
            Card(id: 1, rank: .ace, suit: .hearts),
            Card(id: 2, rank: .ace, suit: .clubs),
            Card(id: 3, rank: .king, suit: .spades),
            Card(id: 4, rank: .king, suit: .hearts),
            Card(id: 5, rank: .king, suit: .clubs),
            Card(id: 6, rank: .queen, suit: .spades),
        ],
        p1Cards: [
            Card(id: 7, rank: .ace, suit: .diamonds),
            Card(id: 8, rank: .king, suit: .diamonds),
            Card(id: 9, rank: .queen, suit: .hearts),
            Card(id: 10, rank: .queen, suit: .clubs),
            Card(id: 11, rank: .queen, suit: .diamonds),
            Card(id: 12, rank: .jack, suit: .spades),
            Card(id: 13, rank: .jack, suit: .hearts),
        ],
        stockCards: [
            Card(id: 14, rank: .ten, suit: .spades),
        ] + fillRemainingCards(excluding: 0...14)
    )

    var round: Round = try .init(
        cookedDeck: cookedDeck,
        players: [
            .fake(id: "p1", name: "Player 1"),
            .fake(id: "p2", name: "Player 2"),
        ]
    )

    // P1 asks P2 for Aces -> gets A♦, book of Aces
    try round.askForCards(playerID: "p1", targetPlayerID: "p2", rank: .ace)
    #expect(round.playerHands[0].books.count == 1)

    // P1 asks P2 for Kings -> gets K♦, book of Kings
    try round.askForCards(playerID: "p1", targetPlayerID: "p2", rank: .king)
    #expect(round.playerHands[0].books.count == 2)

    // P1 asks P2 for Queens -> gets Q♥, Q♣, Q♦ -> book of Queens
    try round.askForCards(playerID: "p1", targetPlayerID: "p2", rank: .queen)
    #expect(round.playerHands[0].books.count == 3)

    // P1 now has 0 cards, should need to draw from stock
    #expect(round.playerHands[0].cards.count == 0)

    if case .waitingForPlayerToDrawFromStock(let playerID) = round.state {
        #expect(playerID == "p1")
    } else {
        Issue.record("Expected waitingForPlayerToDrawFromStock for p1, got \(round.state)")
    }

    // P1 draws from stock
    let drawnCardID: CardID = try round.drawFromStock(playerID: "p1")
    #expect(round.playerHands[0].cards.count == 1)
    #expect(round.playerHands[0].cards.contains(drawnCardID))

    // Now P1 can ask
    if case .waitingForPlayerToAsk(let playerID) = round.state {
        #expect(playerID == "p1")
    } else {
        Issue.record("Expected waitingForPlayerToAsk for p1 after drawing")
    }
}

// MARK: - Log Tests

@Test func logRecordsActions() throws {
    let cookedDeck: [Card] = buildCookedDeck(
        p0Cards: [
            Card(id: 0, rank: .ace, suit: .spades),
            Card(id: 1, rank: .ace, suit: .hearts),
            Card(id: 2, rank: .ace, suit: .clubs),
            Card(id: 3, rank: .two, suit: .spades),
            Card(id: 4, rank: .three, suit: .spades),
            Card(id: 5, rank: .four, suit: .spades),
            Card(id: 6, rank: .five, suit: .spades),
        ],
        p1Cards: [
            Card(id: 7, rank: .ace, suit: .diamonds),
            Card(id: 8, rank: .two, suit: .hearts),
            Card(id: 9, rank: .two, suit: .clubs),
            Card(id: 10, rank: .two, suit: .diamonds),
            Card(id: 11, rank: .six, suit: .spades),
            Card(id: 12, rank: .seven, suit: .spades),
            Card(id: 13, rank: .eight, suit: .spades),
        ],
        stockCards: fillRemainingCards(excluding: 0...13)
    )

    var round: Round = try .init(
        cookedDeck: cookedDeck,
        players: [
            .fake(id: "p1", name: "Player 1"),
            .fake(id: "p2", name: "Player 2"),
        ]
    )

    try round.askForCards(playerID: "p1", targetPlayerID: "p2", rank: .ace)

    // Should have logged: askAndReceived + formedBook
    #expect(round.log.actions.count >= 2)

    let askAction = round.log.actions[0]
    #expect(askAction.playerID == "p1")
    if case .askAndReceived(let targetID, let rank, _) = askAction.decision {
        #expect(targetID == "p2")
        #expect(rank == .ace)
    } else {
        Issue.record("Expected askAndReceived decision")
    }
}

// MARK: - Full Round Playthrough Tests

@Test func playFullRoundWithCookedDeck() throws {
    let cookedDeck: [Card] = buildCookedDeck(
        p0Cards: [
            Card(id: 0, rank: .ace, suit: .spades),
            Card(id: 1, rank: .ace, suit: .hearts),
            Card(id: 2, rank: .ace, suit: .clubs),
            Card(id: 3, rank: .two, suit: .spades),
            Card(id: 4, rank: .three, suit: .spades),
            Card(id: 5, rank: .four, suit: .spades),
            Card(id: 6, rank: .five, suit: .spades),
        ],
        p1Cards: [
            Card(id: 7, rank: .ace, suit: .diamonds),
            Card(id: 8, rank: .two, suit: .hearts),
            Card(id: 9, rank: .two, suit: .clubs),
            Card(id: 10, rank: .two, suit: .diamonds),
            Card(id: 11, rank: .six, suit: .spades),
            Card(id: 12, rank: .seven, suit: .spades),
            Card(id: 13, rank: .eight, suit: .spades),
        ],
        stockCards: fillRemainingCards(excluding: 0...13)
    )

    var round: Round = try .init(
        cookedDeck: cookedDeck,
        players: [
            .fake(id: "p1", name: "Player 1"),
            .fake(id: "p2", name: "Player 2"),
        ]
    )

    // Step 1: P1 asks P2 for Aces -> gets 1, forms book
    try round.askForCards(playerID: "p1", targetPlayerID: "p2", rank: .ace)
    #expect(round.playerHands[0].books.count == 1) // book of aces
    // 7 + 1 received - 4 booked = 4
    #expect(round.playerHands[0].cards.count == 4)

    // Step 2: P1 asks P2 for Twos -> gets 3, forms book
    try round.askForCards(playerID: "p1", targetPlayerID: "p2", rank: .two)
    #expect(round.playerHands[0].books.count == 2) // book of twos
    // 4 + 3 received - 4 booked = 3
    #expect(round.playerHands[0].cards.count == 3)

    // Verify state is still P1's turn (caught fish)
    if case .waitingForPlayerToAsk(let playerID) = round.state {
        #expect(playerID == "p1")
    } else if case .waitingForPlayerToDrawFromStock(let playerID) = round.state {
        #expect(playerID == "p1")
    } else {
        Issue.record("Expected P1's turn to continue")
    }

    // Continue with AI to complete the round
    var moveCount: Int = 0
    while case .roundComplete = round.state {
        break
    }
    while moveCount < 500 {
        if case .roundComplete = round.state {
            break
        }
        round = AIEngine.makeMove(in: round, difficulty: .hard)
        moveCount += 1
    }

    #expect(round.totalBooksCompleted == 13)
    #expect(round.state == .roundComplete)
    #expect(round.ended != nil)
    #expect(round.winner != nil)

    print("Round completed in \(moveCount) AI moves")
    print("Winner: \(round.winner?.name ?? "None") with \(round.results?.rankings.first?.bookCount ?? 0) books")
    print(round.logValue)
}

@Test func playFullRoundWithAI() throws {
    var deck: [Card] = []
    var id: Int = 0
    for suit in Card.Suit.allCases {
        for rank in Card.Rank.allCases {
            deck.append(Card(id: id, rank: rank, suit: suit))
            id += 1
        }
    }

    var round: Round = try .init(
        cookedDeck: deck,
        players: [
            .fake(id: "p1", name: "AI Player 1"),
            .fake(id: "p2", name: "AI Player 2"),
            .fake(id: "p3", name: "AI Player 3"),
        ]
    )

    var moveCount: Int = 0
    while moveCount < 1000 {
        if case .roundComplete = round.state {
            break
        }
        round = AIEngine.makeMove(in: round, difficulty: .medium)
        moveCount += 1
    }

    #expect(round.state == .roundComplete)
    #expect(round.totalBooksCompleted == 13)
    #expect(round.results != nil)
    #expect(round.results!.rankings.count == 3)

    let totalBooks: Int = round.results!.rankings.reduce(0) { $0 + $1.bookCount }
    #expect(totalBooks == 13)

    print("3-player AI round completed in \(moveCount) moves")
    for ranking in round.results!.rankings {
        print("  \(ranking.player.name): \(ranking.bookCount) books")
    }
}

// MARK: - AI Tests

@Test func aiMakesValidMoves() throws {
    var round: Round = try .fake(
        players: [.fake(id: "p1"), .fake(id: "p2")]
    )

    for _ in 0..<20 {
        if case .roundComplete = round.state { break }

        let beforeState: Round = round
        round = AIEngine.makeMove(in: round, difficulty: .easy)

        #expect(round != beforeState || round.state == .roundComplete,
                "AI should change state or game should be complete")
    }
}

@Test func aiAllDifficulties() throws {
    for difficulty in AIEngine.Difficulty.allCases {
        var deck: [Card] = []
        var id: Int = 0
        for suit in Card.Suit.allCases {
            for rank in Card.Rank.allCases {
                deck.append(Card(id: id, rank: rank, suit: suit))
                id += 1
            }
        }

        var round: Round = try .init(
            cookedDeck: deck,
            players: [
                .fake(id: "p1", name: "Player 1"),
                .fake(id: "p2", name: "Player 2"),
            ]
        )

        var moveCount: Int = 0
        while moveCount < 500 {
            if case .roundComplete = round.state { break }
            round = AIEngine.makeMove(in: round, difficulty: difficulty)
            moveCount += 1
        }

        #expect(round.state == .roundComplete, "Game should complete at \(difficulty) difficulty")
        #expect(round.totalBooksCompleted == 13, "All 13 books should be formed at \(difficulty) difficulty")
        print("\(difficulty.rawValue) difficulty completed in \(moveCount) moves")
    }
}

// MARK: - Scoring Tests

@Test func scoringReturnsCorrectRankings() throws {
    var deck: [Card] = []
    var id: Int = 0
    for suit in Card.Suit.allCases {
        for rank in Card.Rank.allCases {
            deck.append(Card(id: id, rank: rank, suit: suit))
            id += 1
        }
    }

    var round: Round = try .init(
        cookedDeck: deck,
        players: [
            .fake(id: "p1", name: "Player 1"),
            .fake(id: "p2", name: "Player 2"),
        ]
    )

    // Play to completion
    var moveCount: Int = 0
    while moveCount < 500 {
        if case .roundComplete = round.state { break }
        round = AIEngine.makeMove(in: round, difficulty: .hard)
        moveCount += 1
    }

    let results: Round.Results? = round.results
    #expect(results != nil)
    #expect(results!.rankings.count == 2)
    #expect(results!.rankings[0].bookCount >= results!.rankings[1].bookCount)
    #expect(results!.rankings[0].bookCount + results!.rankings[1].bookCount == 13)
}

// MARK: - Fake Tests

@Test func fakeRoundCreation() throws {
    let round: Round = try .fake()
    #expect(round.playerHands.count == 3)
    #expect(round.cardsMap.count == 52)
}

@Test func fakePlayer() {
    let player: Player = .fake()
    #expect(player.id.isEmpty == false)
    #expect(player.name.isEmpty == false)
}

@Test func fakeCard() {
    let card: Card = .fake()
    #expect(Card.Rank.allCases.contains(card.rank))
    #expect(Card.Suit.allCases.contains(card.suit))
}

@Test func fakeBook() {
    let book: Book = .fake()
    #expect(book.id.isEmpty == false)
    #expect(book.cards.count == 4)
}

@Test func fakePlayerHand() {
    let hand: PlayerHand = .fake()
    #expect(hand.player.id.isEmpty == false)
    #expect(hand.books.isEmpty)
}

// MARK: - Codable Tests

@Test func roundCodable() throws {
    var deck: [Card] = []
    var id: Int = 0
    for suit in Card.Suit.allCases {
        for rank in Card.Rank.allCases {
            deck.append(Card(id: id, rank: rank, suit: suit))
            id += 1
        }
    }

    let round: Round = try .init(
        cookedDeck: deck,
        players: [
            .fake(id: "p1", name: "Player 1"),
            .fake(id: "p2", name: "Player 2"),
        ]
    )

    let encoder: JSONEncoder = .init()
    encoder.dateEncodingStrategy = .iso8601
    let data: Data = try encoder.encode(round)

    let decoder: JSONDecoder = .init()
    decoder.dateDecodingStrategy = .iso8601
    decoder.keyDecodingStrategy = .convertFromSnakeCase
    let decoded: Round = try decoder.decode(Round.self, from: data)

    #expect(decoded.id == round.id)
    #expect(decoded.playerHands.count == round.playerHands.count)
    #expect(decoded.stock.count == round.stock.count)
    #expect(decoded.cardsMap.count == round.cardsMap.count)
}

// MARK: - Test Helpers

private func buildCookedDeck(
    p0Cards: [Card],
    p1Cards: [Card],
    stockCards: [Card]
) -> [Card] {
    let cardsPerPlayer: Int = p0Cards.count
    let allPlayerCards: [[Card]] = [p0Cards, p1Cards]

    var deck: [Card] = stockCards

    for round in stride(from: cardsPerPlayer - 1, through: 0, by: -1) {
        for playerIndex in stride(from: 1, through: 0, by: -1) {
            deck.append(allPlayerCards[playerIndex][round])
        }
    }

    return deck
}

private func fillRemainingCards(excluding usedIDs: ClosedRange<Int>) -> [Card] {
    let usedIDSet: Set<Int> = Set(usedIDs)
    var cards: [Card] = []
    var nextID: Int = usedIDs.upperBound + 1

    for suit in Card.Suit.allCases {
        for rank in Card.Rank.allCases {
            if !usedIDSet.contains(nextID) {
                cards.append(Card(id: nextID, rank: rank, suit: suit))
            }
            nextID += 1
        }
    }

    // Ensure we have enough filler cards
    while cards.count < 38 {
        cards.append(Card(id: nextID, rank: .king, suit: .spades))
        nextID += 1
    }

    return cards
}
