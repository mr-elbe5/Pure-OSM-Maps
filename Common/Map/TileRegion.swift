/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// A geographic region with a zoom range and all the tiles that cover it.
///
/// Used by ``MapPreloader`` to decide which tiles to download. The tiles are
/// computed when the region is created.
class TileRegion : CoordinateRegion{

    /// The lowest zoom level.
    var minZoom : Int = 0
    /// The highest zoom level.
    var maxZoom : Int = 0
    /// The total number of tiles over all zoom levels.
    var size : Int = 0

    /// The tiles of the region, one grid per zoom level.
    var tiles = TileDataBlock()

    /// Creates an empty region with no tiles.
    override init(){
        super.init()
    }

    /// Creates a region from a coordinate region and a zoom range, and computes
    /// its tiles.
    init(coordinateRegion: CoordinateRegion, minZoom: Int, maxZoom: Int){
        self.minZoom = minZoom
        self.maxZoom = maxZoom
        super.init(minLatitude: coordinateRegion.minLatitude, maxLatitude: coordinateRegion.maxLatitude, minLongitude: coordinateRegion.minLongitude, maxLongitude: coordinateRegion.maxLongitude)
        tiles.setup(minZoom: minZoom, maxZoom: maxZoom, minLon: minLongitude, maxLon: maxLongitude, minLat: minLatitude, maxLat: maxLatitude)
        size = tiles.size
    }
    
    /// Creates a region from its bounds and a zoom range, and computes its tiles.
    init(minLatitude: CLLocationDegrees, maxLatitude: CLLocationDegrees, minLongitude: CLLocationDegrees, maxLongitude: CLLocationDegrees, minZoom: Int,  maxZoom: Int){
        self.minZoom = minZoom
        self.maxZoom = maxZoom
        super.init(minLatitude: minLatitude, maxLatitude: maxLatitude, minLongitude: minLongitude, maxLongitude: maxLongitude)
        tiles.setup(minZoom: minZoom, maxZoom: maxZoom, minLon: minLongitude, maxLon: maxLongitude, minLat: minLatitude, maxLat: maxLatitude)
        size = tiles.size
    }
    
    /// Decodes only the coordinate bounds. The zoom range, ``size`` and
    /// ``tiles`` are not restored.
    required init(from decoder: Decoder) throws {
        try super.init(from: decoder)
    }

    /// Returns a new region with the same bounds but a different zoom range.
    func getCopy(minZoom: Int, maxZoom: Int) -> TileRegion{
        let tileRegion = TileRegion(minLatitude: minLatitude, maxLatitude: maxLatitude, minLongitude: minLongitude, maxLongitude: maxLongitude, minZoom: minZoom, maxZoom: maxZoom)
        return tileRegion
    }
    
    /// Returns the region as JSON and logs its size.
    /// - Note: Currently not used.
    func getJson() -> String{
        let json:String = toJSON()
        print("encoded tile region size: \(json.size())")
        return json
    }
    
    /// A description for logging: the bounds and the tile count.
    override var string : String{
        super.string + ", size = \(size)"
    }
    
}
