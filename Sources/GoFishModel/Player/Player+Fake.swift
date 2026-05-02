import Foundation

extension Player {
    public static func fake(
        id: PlayerID = UUID().uuidString,
        name: String = Lorem.firstName,
        imageURL: URL? = .randomImageURL
    ) -> Player {
        .init(
            id: id,
            name: name,
            imageURL: imageURL
        )
    }
}
