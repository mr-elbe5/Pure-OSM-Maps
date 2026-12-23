/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CoreLocation

/// A geographic point with optional altitude and timestamp.
///
/// This is the base class for points on the map, e.g. `Trackpoint`.
/// Because it is a class, points in a list can be changed in place, e.g. the
/// ``selected`` flag used by ``MapPointList``.
///
/// Only latitude, longitude, altitude and timestamp are saved.
/// ``selected`` exists only while the app runs.
class Mappoint: Codable, Equatable{

    /// A point at latitude 0, longitude 0.
    static var zero = Mappoint(coordinate: .zero)

    /// Two points are equal if they have the same coordinate. Altitude and
    /// timestamp are ignored.
    static func == (lhs: Mappoint, rhs: Mappoint) -> Bool {
        lhs.coordinate.latitude == rhs.coordinate.latitude && lhs.coordinate.longitude == rhs.coordinate.longitude
    }
    
    enum CodingKeys: String, CodingKey {
        case latitude
        case longitude
        case altitude
        case timestamp
    }
    
    /// Latitude in degrees.
    var latitude: Double
    /// Longitude in degrees.
    var longitude: Double
    /// Altitude in meters, if known.
    var altitude: Double? = nil
    /// The time the point was recorded, if known.
    var timestamp: Date? = nil

    //runtime
    /// Whether the point is selected in a list. Not saved.
    var selected: Bool = false

    /// The point's coordinate. Setting it updates ``latitude`` and ``longitude``.
    var coordinate: CLLocationCoordinate2D{
        get{
            CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        }
        set{
            latitude = newValue.latitude
            longitude = newValue.longitude
        }
    }
    
    /// The point as a `CLLocation`.
    ///
    /// Accuracy, course and speed are `0`. If the point has an altitude but no
    /// timestamp, `Date.zero` is used as the timestamp.
    var location: CLLocation{
        get{
            if let altitude = altitude{
                if let timestamp = timestamp{
                    return CLLocation(coordinate: coordinate, altitude: altitude, horizontalAccuracy: 0, verticalAccuracy: 0, course: 0, speed: 0, timestamp: timestamp)
                }
                return CLLocation(coordinate: coordinate, altitude: altitude, horizontalAccuracy: 0, verticalAccuracy: 0, course: 0, speed: 0, timestamp: Date.zero)
            }
            return CLLocation(latitude: latitude, longitude: longitude)
        }
    }
    
    init(latitude: Double, longitude: Double, altitude: Double? = nil, timestamp: Date? = nil) {
        self.latitude = latitude
        self.longitude = longitude
        self.altitude = altitude
        self.timestamp = timestamp
    }
    
    init(coordinate: CLLocationCoordinate2D, altitude: Double? = nil, timestamp: Date? = nil) {
        self.latitude = coordinate.latitude
        self.longitude = coordinate.longitude
        self.altitude = altitude
        self.timestamp = timestamp
    }
    
    /// Creates a point from a location, including its altitude and timestamp.
    init(location: CLLocation) {
        self.latitude = location.coordinate.latitude
        self.longitude = location.coordinate.longitude
        self.altitude = location.altitude
        self.timestamp = location.timestamp
    }
    
    required init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        latitude = try values.decode(Double.self, forKey: .latitude)
        longitude = try values.decode(Double.self, forKey: .longitude)
        altitude = try values.decodeIfPresent(Double.self, forKey: .altitude)
        timestamp = try values.decodeIfPresent(Date.self, forKey: .timestamp)
    }
    
    func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(latitude, forKey: .latitude)
        try container.encode(longitude, forKey: .longitude)
        try container.encodeIfPresent(altitude, forKey: .altitude)
        try container.encodeIfPresent(timestamp, forKey: .timestamp)
    }
    
}

