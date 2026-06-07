import Foundation
import SwiftData

@Model
final class DreamCharacterRef {
    @Attribute(.unique) var id: UUID
    var name: String
    var role: String  // family, friend, stranger, fictional, animal, unknown
    var characterDescription: String

    var dream: Dream?

    init(
        id: UUID = UUID(),
        name: String,
        role: String = "unknown",
        characterDescription: String = ""
    ) {
        self.id = id
        self.name = name
        self.role = role
        self.characterDescription = characterDescription
    }
}
