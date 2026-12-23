/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CoreLocation

/// The device's latest known location and heading.
///
/// Updated by ``LocationService``. It is also the service's delegate, and
/// moves the map to the new location when `Settings.shared.followLocation`
/// is on.
///
/// - Note: This class is not `@Observable`, so views are not updated
///   automatically when the location changes.
class LocationStatus: Identifiable{

    /// The app-wide location status.
    static var shared = LocationStatus()

    /// The latest location. Until the first update this is
    /// ``MapDefaults/startLocation``, which has an accuracy of `0`.
    var location: CLLocation
    /// The latest true heading in degrees (0 = north).
    var direction: CLLocationDirection

    /// The coordinate of the latest location.
    var coordinate: CLLocationCoordinate2D {
        return location.coordinate
    }

    /// The horizontal accuracy of the latest location in meters
    /// (negative if invalid).
    var accuracy: CLLocationAccuracy {
        return location.horizontalAccuracy
    }

    /// Creates a status at ``MapDefaults/startLocation``, facing north.
    init(){
        location = MapDefaults.startLocation
        direction = 0
    }

}

extension LocationStatus: LocationServiceDelegate{

    /// Stores the new location, centers the map on it if following is on, and
    /// passes it to ``TrackRecorder`` while recording.
    func locationChanged(to location: CLLocation) {
        self.location = location
        if Settings.shared.followLocation{
            MapStatus.shared.moveToCoordinate(coordinate)
        }
        if TrackRecorder.shared.recording{
            TrackRecorder.shared.locationChanged(to: location)
        }
    }
    
    /// Stores the new heading.
    func directionChanged(to direction: CLLocationDirection) {
        self.direction = direction
    }
    
}


