import CoreLocation
import Foundation

struct NavigationInstruction: Identifiable, Equatable {
    let id: Int
    let text: String
    let distanceMeters: CLLocationDistance

    var distanceDescription: String {
        Measurement(value: distanceMeters, unit: UnitLength.meters)
            .formatted(.measurement(width: .abbreviated, usage: .road))
    }
}
