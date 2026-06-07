import Foundation
import SwiftData

@Model
final class DreamLocationRef {
    @Attribute(.unique) var id: UUID
    var name: String
    var locationType: String  // indoor, outdoor, abstract, unknown
    var locationDescription: String

    var dream: Dream?

    init(
        id: UUID = UUID(),
        name: String,
        locationType: String = "unknown",
        locationDescription: String = ""
    ) {
        self.id = id
        self.name = name
        self.locationType = locationType
        self.locationDescription = locationDescription
    }
}
