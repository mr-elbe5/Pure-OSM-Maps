/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation

/// The minimum time between two recorded trackpoints.
///
/// The raw value is the interval in seconds and is stored in the settings.
enum TrackpointInterval: String, CaseIterable, Identifiable{
    /// 5 seconds.
    case extrashort = "5"
    /// 10 seconds.
    case short = "10"
    /// 20 seconds.
    case medium = "20"
    /// 1 minute.
    case long = "60"
    /// 5 minutes.
    case extralong = "300"

    var id: Self { self }

    /// The interval in seconds.
    var interval: Double {
        Double(rawValue) ?? .zero
    }
}

/// A list of interval options, e.g. for a picker or slider.
typealias TrackpointIntervalList = Array<TrackpointInterval>

extension TrackpointIntervalList{

    /// All available options in ascending order.
    static var shared: TrackpointIntervalList = TrackpointInterval.allCases

    /// The intervals in seconds, in list order.
    var values: Array<Double>{
        var list = Array<Double>()
        for i in 0..<count{
            list.append(self[i].interval)
        }
        return list
    }
    
    /// Returns the position of an option in the list, or `0` if it is not found.
    func indexOf(interval: TrackpointInterval) -> Int{
        for i in 0..<count{
            if self[i] == interval{
                return i
            }
        }
        return 0
    }
    
}

