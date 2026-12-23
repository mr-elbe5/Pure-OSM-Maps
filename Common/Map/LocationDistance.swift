/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The minimum distance between two recorded locations, used as a distance filter
/// for location updates.
///
/// The raw value is stored in the settings. Apart from ``gps``, it is the
/// distance in meters.
enum LocationDistance: String, CaseIterable, Identifiable{
    /// Uses the current horizontal GPS accuracy as the distance.
    case gps = "gpsAccuracy"
    /// 10 meters.
    case tight = "10"
    /// 20 meters.
    case medium = "20"
    /// 50 meters.
    case wide = "50"
    /// 100 meters.
    case extraWide = "100"

    var id: Self { self }

    /// The distance in meters.
    ///
    /// For ``gps`` this is the horizontal accuracy of the latest location from
    /// ``LocationStatus``, so the value changes over time.
    var distance: Double {
        if self == .gps{
            return LocationStatus.shared.location.horizontalAccuracy
        }
        return Double(rawValue) ?? .infinity
    }
}

/// A list of distance filter options, e.g. for a picker or slider.
typealias LocationDistanceList = Array<LocationDistance>

extension LocationDistanceList{

    /// All available options in ascending order.
    static var shared: LocationDistanceList = LocationDistance.allCases

    /// The distances in meters, in list order.
    var values: Array<Double>{
        var list = Array<Double>()
        for i in 0..<count{
            list.append(self[i].distance)
        }
        return list
    }
    
    /// Returns the position of an option in the list, or `0` if it is not found.
    func indexOf(distance: LocationDistance) -> Int{
        for i in 0..<count{
            if self[i] == distance{
                return i
            }
        }
        return 0
    }
    
}


