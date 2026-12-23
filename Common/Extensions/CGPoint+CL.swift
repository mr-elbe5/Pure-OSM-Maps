/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import CoreLocation

/// Conversions between world points (see ``World``) and coordinates.
extension CGPoint{

    /// Creates the world point of a coordinate.
    init(_ coord: CLLocationCoordinate2D){
        self.init(x: World.worldX(coord.longitude), y:  World.worldY(coord.latitude))
    }
    
    /// The coordinate of this world point.
    var coordinate : CLLocationCoordinate2D{
        let longitude = x/World.fullExtent*360.0 - 180.0
        let latitude = atan(sinh(CGFloat.pi - (y/World.fullExtent)*2*CGFloat.pi))*(180.0/CGFloat.pi)
        return CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
    
    /// The distance in meters between two world points.
    func distance(to: CGPoint) -> CLLocationDistance{
        coordinate.distance(to: to.coordinate)
    }
    
    /// The point moved back into the world by one world width if it lies
    /// beyond the right edge.
    var normalizedPoint : CGPoint{
        if x > World.worldSize.width{
            return CGPoint(x: x - World.worldSize.width, y: y)
        }
        return self
    }
    
}
