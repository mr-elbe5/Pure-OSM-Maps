/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CoreLocation

/// A map point with an address (street and city) and an elevation, both
/// looked up online.
///
/// Call ``updateLocation(onCompletion:)`` to fill in the address (reverse
/// geocoding with `CLPlacemark`) and the altitude (``ElevationProvider``).
///
/// - Note: Currently not used outside this file.
class LocationData: Mappoint{

    /// Updates the address and elevation of several locations.
    ///
    /// `nil` entries count as errors.
    ///
    /// - Warning: The completion counter is updated from the callbacks, which
    ///   can run on different threads, so it is not thread-safe. `result` is
    ///   never called for an empty list.
    ///
    /// - Parameter result: Called once, when all locations are done, with
    ///   `false` if there was a `nil` entry.
    static func updateLocations(for locations: [LocationData?], result: @escaping(Bool) -> Void){
        var done = 0
        var hasErrors: Bool = false
        for i in 0..<locations.count{
            if let location = locations[i]{
                location.updateLocation(){
                    done += 1
                    if done == locations.count{
                        result(!hasErrors)
                    }
                }
            }
            else{
                done += 1
                hasErrors = true
                if done == locations.count{
                    result(false)
                }
            }
        }
    }
    
    private enum CodingKeys: String, CodingKey {
        case street
        case city
    }
    
    /// The street (and house number, if known), or empty.
    var street: String
    /// The city, or empty.
    var city: String

    /// Whether address and elevation have been looked up. Not saved.
    var isUpdated: Bool = false

    /// `false` for the placeholder coordinate 0°, 0°.
    var hasValidCoordinate: Bool {
        return coordinate != .zero
    }

    /// Creates a location without a coordinate (0°, 0°).
    init(){
        street = ""
        city = ""
        super.init(coordinate: .zero)
    }
    
    init(coordinate: CLLocationCoordinate2D){
        street = ""
        city = ""
        super.init(coordinate: coordinate)
    }
    
    override init(location: CLLocation){
        street = ""
        city = ""
        super.init(location: location)
    }
    
    /// Creates a copy of another location. `selected` and `isUpdated` are not copied.
    init(original: LocationData){
        self.street = original.street
        self.city = original.city
        super.init(coordinate: original.coordinate, altitude: original.altitude, timestamp: original.timestamp)
    }
    
    required init(from decoder: Decoder) throws {
        let values: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        street = try values.decodeIfPresent(String.self, forKey: .street) ?? ""
        city = try values.decodeIfPresent(String.self, forKey: .city) ?? ""
        try super.init(from: decoder)
    }
    
    override func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try super .encode(to: encoder)
        try container.encode(self.street, forKey: .street)
        try container.encode(self.city, forKey: .city)
    }
    
    /// The location in world coordinates (see ``World``).
    var worldPoint: CGPoint{
        CGPoint(coordinate)
    }

    /// Street and city on separate lines, or whichever is known.
    var address: String{
        if !street.isEmpty{
            if !city.isEmpty{
                return "\(street)\n\(city)"
            }
            return street
        }
        if !city.isEmpty{
            return city
        }
        return ""
    }
    
    /// Street and city separated by a comma, or whichever is known.
    var flatAddress: String{
        if !street.isEmpty{
            if !city.isEmpty{
                return "\(street), \(city)"
            }
            return street
        }
        if !city.isEmpty{
            return city
        }
        return ""
    }
    
    /// Looks up the address and then the elevation, unless this was already
    /// done or the coordinate is not valid.
    ///
    /// If the address lookup fails, street and city are kept. If the elevation
    /// lookup fails, the altitude is set to `0`.
    ///
    /// - Parameter onCompletion: Called when done, possibly on a background
    ///   thread. Called immediately if there is nothing to do.
    func updateLocation(onCompletion: (() -> Void)? = nil){
        if !isUpdated, hasValidCoordinate{
            CLPlacemark.getPlacemark(for: coordinate, result: { placemark in
                if let placemark = placemark {
                    self.street = placemark.street ?? ""
                    self.city = placemark.city ?? ""
                }
                ElevationProvider.shared.getElevation(for: self.coordinate){ result in
                    self.altitude = result
                    self.isUpdated = true
                    onCompletion?()
                }
            })
        }
        else{
            onCompletion?()
        }
    }

}

/// A list of locations with selection helpers.
///
/// The helpers are the same as those of ``MapPointList``, which also covers
/// `LocationData` because it is a `Mappoint`.
typealias LocationList<T: LocationData> = Array<T>

extension LocationList{

    var allSelected: Bool{
        get{
            allSatisfy({
                $0.selected
            })
        }
    }
    
    var allUnselected: Bool{
        get{
            allSatisfy({
                !$0.selected
            })
        }
    }
    
    var anySelected: Bool{
        get{
            !allUnselected
        }
    }
    
    mutating func selectAll(){
        for item in self{
            item.selected = true
        }
    }
    
    mutating func deselectAll(){
        for item in self{
            item.selected = false
        }
    }
    
    mutating func toggleSelection(){
        var selected = false
        for item in self{
            if item.selected{
                selected = true
                break
            }
        }
        for item in self{
            item.selected = !selected
        }
    }
    
}




