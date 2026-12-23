/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// A rectangular geographic area, given by its latitude and longitude bounds.
///
/// Used for the visible map area, track bounds, search areas and preload
/// regions (see the subclass ``TileRegion``). Regions crossing the 180°
/// meridian are not supported.
class CoordinateRegion: Equatable, Codable{

    /// Two regions are equal if all four bounds are equal.
    static func == (lhs: CoordinateRegion, rhs: CoordinateRegion) -> Bool {
        lhs.maxLatitude == rhs.maxLatitude && lhs.minLatitude == rhs.minLatitude && lhs.maxLongitude == rhs.maxLongitude && lhs.minLongitude == rhs.minLongitude
    }
    
    /// An empty region at latitude 0, longitude 0.
    static var zero = CoordinateRegion()
    
    private enum CodingKeys: String, CodingKey {
        case minLatitude
        case maxLatitude
        case minLongitude
        case maxLongitude
    }
    
    /// Southern bound in degrees.
    var minLatitude : CLLocationDegrees
    /// Northern bound in degrees.
    var maxLatitude : CLLocationDegrees
    /// Western bound in degrees.
    var minLongitude : CLLocationDegrees
    /// Eastern bound in degrees.
    var maxLongitude : CLLocationDegrees

    /// The midpoint of the bounds in degrees. Because of the Mercator
    /// projection, this is not exactly the center of the region on the map.
    var center: CLLocationCoordinate2D{
        CLLocationCoordinate2D(latitude: (minLatitude + maxLatitude)/2, longitude: (minLongitude + maxLongitude)/2)
    }

    /// The region in world coordinates (see ``World``). The origin is the
    /// north-west corner.
    var worldRect: CGRect{
        let x = World.worldX(minLongitude)
        let y = World.worldY(maxLatitude)
        return CGRect(x: x, y: y, width: World.worldX(maxLongitude) - x, height: World.worldY(minLatitude) - y)
    }
    
    /// Creates an empty region at latitude 0, longitude 0.
    init (){
        minLatitude = 0
        maxLatitude = 0
        minLongitude = 0
        maxLongitude = 0
    }
    
    /// Creates a region from its north-west and south-east corners.
    init(topLeft: CLLocationCoordinate2D, bottomRight: CLLocationCoordinate2D){
        maxLatitude = topLeft.latitude
        minLatitude = bottomRight.latitude
        minLongitude = topLeft.longitude
        maxLongitude = bottomRight.longitude
    }
    
    init(minLatitude: CLLocationDegrees, maxLatitude: CLLocationDegrees, minLongitude: CLLocationDegrees, maxLongitude: CLLocationDegrees){
        self.minLatitude = minLatitude
        self.maxLatitude = maxLatitude
        self.minLongitude = minLongitude
        self.maxLongitude = maxLongitude
    }
    
    /// Decodes a saved region. Missing bounds become `0`.
    required init(from decoder: Decoder) throws {
        let values: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        minLatitude = try values.decodeIfPresent(Double.self, forKey: .minLatitude) ?? 0
        minLongitude = try values.decodeIfPresent(Double.self, forKey: .minLongitude) ?? 0
        maxLatitude = try values.decodeIfPresent(Double.self, forKey: .maxLatitude) ?? 0
        maxLongitude = try values.decodeIfPresent(Double.self, forKey: .maxLongitude) ?? 0
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(minLatitude, forKey: .minLatitude)
        try container.encode(minLongitude, forKey: .minLongitude)
        try container.encode(maxLatitude, forKey: .maxLatitude)
        try container.encode(maxLongitude, forKey: .maxLongitude)
    }
    
    /// Returns whether a coordinate lies inside the region, bounds included.
    /// - Note: Currently not used.
    func contains(coordinate: CLLocationCoordinate2D) -> Bool{
        coordinate.latitude >= minLatitude && coordinate.latitude <= maxLatitude && coordinate.longitude >= minLongitude && coordinate.longitude <= maxLongitude
    }
    
    /// Returns the highest zoom level at which the region needs fewer than
    /// `num / 2` tiles, searching from ``World/maxZoom`` down.
    ///
    /// Returns ``World/minZoom`` if no level from `maxZoom` down to
    /// `minZoom + 1` qualifies.
    /// - Note: Currently not used.
    func getMaxZoomForTileNumber(_ num: Int) -> Int{
        for i in 0..<World.maxZoom - World.minZoom{
            let z = World.maxZoom - i
            let minX = World.tileX(minLongitude, withZoom: z)
            let minY = World.tileY(maxLatitude, withZoom: z)
            let maxX = World.tileX(maxLongitude, withZoom: z)
            let maxY = World.tileY(minLatitude, withZoom: z)
            if 2*(maxX - minX + 1)*(maxY - minY + 1) < num{
                return z
            }
        }
        return World.minZoom
    }
    
    /// A description of the bounds, for logging.
    open var string : String{
        "minLatitude = \(minLatitude), maxLatitude = \(maxLatitude), minLongitude = \(minLongitude), maxLongitude = \(maxLongitude)"
    }
    
}
