import Foundation

extension Card {
    public enum Rank: String, Equatable, Hashable, CaseIterable, Comparable, Codable, Sendable {
        case ace
        case two
        case three
        case four
        case five
        case six
        case seven
        case eight
        case nine
        case ten
        case jack
        case queen
        case king

        public var displayableName: String {
            switch self {
            case .ace: "Ace"
            case .two: "Two"
            case .three: "Three"
            case .four: "Four"
            case .five: "Five"
            case .six: "Six"
            case .seven: "Seven"
            case .eight: "Eight"
            case .nine: "Nine"
            case .ten: "Ten"
            case .jack: "Jack"
            case .queen: "Queen"
            case .king: "King"
            }
        }

        public var shortDisplayValue: String {
            switch self {
            case .ace: "A"
            case .two: "2"
            case .three: "3"
            case .four: "4"
            case .five: "5"
            case .six: "6"
            case .seven: "7"
            case .eight: "8"
            case .nine: "9"
            case .ten: "10"
            case .jack: "J"
            case .queen: "Q"
            case .king: "K"
            }
        }

        private var sortOrder: Int {
            switch self {
            case .two: 0
            case .three: 1
            case .four: 2
            case .five: 3
            case .six: 4
            case .seven: 5
            case .eight: 6
            case .nine: 7
            case .ten: 8
            case .jack: 9
            case .queen: 10
            case .king: 11
            case .ace: 12
            }
        }

        public static func < (lhs: Card.Rank, rhs: Card.Rank) -> Bool {
            lhs.sortOrder < rhs.sortOrder
        }
    }
}
