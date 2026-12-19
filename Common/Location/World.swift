/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CoreLocation

/// Conversions between geographic coordinates, map pixels and tile numbers,
/// using the Web Mercator projection of OpenStreetMap.
///
/// ## Coordinate spaces
/// - **Geographic:** latitude/longitude in degrees (`CLLocationCoordinate2D`).
/// - **Projected:** both axes normalized to `0...1`; x grows east from 180° W,
///   y grows south from about 85.05° N (see ``projectedLatitude(_:)``).
/// - **World:** projected × ``fullExtent``, i.e. pixels at ``maxZoom``.
///   Used for geometry that must not depend on the current zoom.
/// - **Scaled:** world × `downScale`, i.e. pixels at a given zoom level,
///   where `downScale = 2^(zoom − maxZoom)` (see ``downScaleFromWorld(to:)``).
///   The map view works in this space.
///
/// Tile numbers at zoom `z` are `floor(projected × 2^z)` on each axis.
struct World{

    /// The highest zoom level (most detail).
    static var maxZoom : Int = 18
    /// The lowest zoom level the map allows.
    static var minZoom : Int = 4
    /// Edge length of a tile in pixels.
    static let tileExtent : Double = 256.0
    /// Size of a tile in pixels.
    static let tileSize : CGSize = CGSize(width: tileExtent, height: tileExtent)
    /// Edge length of the whole world in pixels at ``maxZoom``.
    static var fullExtent = pow(2,Double(maxZoom))*tileExtent
    /// Circumference of the earth at the equator in meters.
    static let equatorInMeters : CGFloat = 40075016.686
    /// Size of the whole world in world coordinates.
    static var worldSize = CGSize(width: fullExtent, height: fullExtent)
    /// The whole world in world coordinates.
    static var worldRect = CGRect(origin: CGPoint(x: 0, y: 0), size: worldSize)
    /// How many world widths can be scrolled horizontally.
    /// - Note: Currently not used outside this type.
    static var scrollWidthFactor : CGFloat = 3
    /// Width of the horizontally scrollable area (``scrollWidthFactor`` worlds).
    /// - Note: Currently not used outside this type.
    static var scrollableWorldSize = CGSize(width: scrollWidthFactor*fullExtent, height: fullExtent)

    /// Changes ``maxZoom`` and recomputes all sizes that depend on it.
    ///
    /// - Important: Existing world coordinates (and saved `downScale` values)
    ///   become invalid. Currently not used.
    static func setMaxZoom(_ maxZoom: Int){
        World.maxZoom = maxZoom
        World.fullExtent = pow(2,Double(World.maxZoom))*tileExtent
        World.worldSize = CGSize(width: World.fullExtent, height: World.fullExtent)
        World.worldRect = CGRect(origin: CGPoint(x: 0, y: 0), size: World.worldSize)
        World.scrollableWorldSize = CGSize(width: World.scrollWidthFactor*World.fullExtent, height: World.fullExtent)
    }
    
    /// Converts a north–south distance in meters to degrees of latitude
    /// (approximation for a spherical earth).
    /// - Note: Currently not used.
    static func latitudeDegreesForMeters(_ meters: CLLocationDistance) -> CLLocationDegrees{
        meters/equatorInMeters*360
    }

    /// Intended to convert an east–west distance in meters to degrees of
    /// longitude at a latitude.
    ///
    /// - Warning: Not correct as written: `cos` expects radians but gets
    ///   degrees, and the result should be divided by the cosine, not
    ///   multiplied. Currently not used.
    static func longitudeDegreesForMetersAtLatitude(_ meters: CLLocationDistance, lat: CLLocationDegrees) -> CLLocationDegrees{
        meters/equatorInMeters*360*cos(lat)
    }

    /// Intended to return the meters per map pixel at a latitude.
    ///
    /// - Warning: `cos` gets degrees instead of radians, and the result is the
    ///   value for zoom 0, not for world coordinates. Currently only used by
    ///   ``mapPointsPerMeterAtLatitude(_:)``, which is not used either.
    static func metersPerMapPointAtLatitude(_ lat: CLLocationDegrees) -> CLLocationDistance{
        equatorInMeters/tileExtent*cos(lat)
    }

    /// The inverse of ``metersPerMapPointAtLatitude(_:)``, with the same issues.
    /// - Note: Currently not used.
    static func mapPointsPerMeterAtLatitude(_ lat: CLLocationDegrees) -> Double{
        1/metersPerMapPointAtLatitude(lat)
    }

    /// Projects a longitude to `0...1` (0 = 180° W, 1 = 180° E).
    static func projectedLongitude(_ longitude: Double) -> Double {
        (longitude + 180)/360.0
    }

    /// Projects a latitude to `0...1` with the Web Mercator formula
    /// (0 ≈ 85.05° N, 1 ≈ 85.05° S). Latitudes beyond that range give
    /// values outside `0...1`.
    static func projectedLatitude(_ latitude: Double) -> Double {
        (1 - log( tan(latitude * Double.pi/180.0 ) + 1/cos(latitude * Double.pi / 180.0 ))/Double.pi)/2
    }

    /// The world x coordinate of a longitude, rounded to whole pixels.
    static func worldX(_ longitude: Double) -> Double {
        round(projectedLongitude(longitude)*World.fullExtent)
    }

    /// The world y coordinate of a latitude, rounded to whole pixels.
    static func worldY(_ latitude: Double) -> Double {
        round(projectedLatitude(latitude)*World.fullExtent)
    }

    /// The world point of a coordinate. Same as `CGPoint(coordinate)`.
    static func worldPoint(coordinate: CLLocationCoordinate2D) -> CGPoint {
        CGPoint(x: worldX(coordinate.longitude), y: worldY(coordinate.latitude))
    }

    /// The coordinate of a world point (inverse Web Mercator).
    static func coordinate(worldX : Double, worldY : Double) -> CLLocationCoordinate2D {
        let lon = worldX/World.fullExtent*360.0 - 180.0
        let lat = atan( sinh (Double.pi - (worldY/World.fullExtent)*2*Double.pi)) * (180.0/Double.pi)
        return CLLocationCoordinate2D(latitude: lat, longitude: lon)
    }
    
    // scaling/zooming

    /// The factor from scaled coordinates at `zoom` to world coordinates:
    /// `2^(maxZoom − zoom)`.
    /// - Note: Currently not used.
    static func upScaleToWorld(from zoom: Int) -> Double{
        pow(2.0, CGFloat(maxZoom - zoom))
    }

    /// The factor from world coordinates to scaled coordinates at `zoom`:
    /// `2^(zoom − maxZoom)`, e.g. `1/16` at zoom 14.
    static func downScaleFromWorld(to zoom: Int) -> Double{
        pow(2.0, CGFloat(zoom - maxZoom))
    }

    /// Returns `floor(log2(scale))`: the number of zoom levels that an
    /// enlargement by `scale` corresponds to (negative for `scale < 1`).
    ///
    /// Returns ``maxZoom`` for a scale of `0`.
    static func zoomLevelAtUpScale(scale: CGFloat) -> Int{
        if scale == 0{
            return maxZoom
        }
        return Int(floor(log2(scale)))
    }
    
    /// The zoom level for a `downScale` factor; the inverse of
    /// ``downScaleFromWorld(to:)`` for exact powers of two.
    static func zoomLevelAtDownScale(_ downScale: CGFloat) -> Int{
        if downScale == 0{
            return maxZoom
        }
        return maxZoom - zoomLevelAtUpScale(scale: 1.0/downScale)
    }

    /// Converts a scaled point to world coordinates. Returns `.zero` for a
    /// `downScale` of `0`.
    static func worldPointFromScaledPoint(scaledPoint: CGPoint, downScale: Double) -> CGPoint{
        if downScale == 0{
            return CGPoint()
        }
        return CGPoint(x: scaledPoint.x/downScale, y: scaledPoint.y/downScale)
    }
    
    /// Converts a scaled rectangle, given by its components, to world
    /// coordinates. Returns `.zero` for a `downScale` of `0`.
    static func worldRect(scaledX : Double, scaledY : Double, scaledWidth: Double, scaledHeight: Double, downScale: Double) -> CGRect{
        if downScale == 0{
            return CGRect()
        }
        return CGRect(origin: CGPoint(x: scaledX/downScale, y: scaledY/downScale), size: CGSize(width: scaledWidth/downScale, height: scaledHeight/downScale))
    }
    
    /// Converts a scaled rectangle to world coordinates.
    static func worldRect(scaledRect: CGRect, downScale: Double) -> CGRect{
        worldRect(scaledX: scaledRect.origin.x, scaledY: scaledRect.origin.y, scaledWidth: scaledRect.size.width, scaledHeight: scaledRect.size.height, downScale: downScale)
    }
    
    /// The coordinate of a scaled point.
    ///
    /// World x values beyond the right edge are wrapped once back into the
    /// world, so the map can be dragged past 180° E.
    static func coordinate(scaledPoint: CGPoint, downScale: Double) -> CLLocationCoordinate2D {
        let mapPoint = worldPointFromScaledPoint(scaledPoint: scaledPoint, downScale: downScale).normalizedPoint
        return mapPoint.coordinate
    }
    
    /// Edge length of the whole world in pixels at a scale.
    /// - Note: Currently not used.
    static func scaledExtent(downScale: Double) -> Double {
        fullExtent*downScale
    }

    /// The scaled x coordinate of a longitude, rounded to whole pixels.
    static func scaledX(_ longitude: Double, downScale: Double) -> Double {
        round(projectedLongitude(longitude)*fullExtent*downScale)
    }

    /// The scaled y coordinate of a latitude, rounded to whole pixels.
    static func scaledY(_ latitude: Double, downScale: Double) -> Double {
        round(projectedLatitude(latitude)*fullExtent*downScale)
    }

    /// The scaled point of a coordinate: its pixel position at the zoom level
    /// given by `downScale`.
    static func scaledPoint(_ coordinate: CLLocationCoordinate2D, downScale: Double) -> CGPoint {
        CGPoint(x: scaledX(coordinate.longitude, downScale: downScale), y: scaledY(coordinate.latitude, downScale: downScale))
    }

    // zoom related

    /// The tile column of a longitude at zoom 0, which is always `0` inside
    /// the world. Currently not used; see ``tileX(_:withZoom:)``.
    static func tileX(_ longitude: Double) -> Int {
        Int(floor(projectedLongitude(longitude)))
    }

    /// The tile column that contains a longitude at a zoom level.
    static func tileX(_ longitude: Double, withZoom zoom: Int) -> Int {
        Int(floor(projectedLongitude(longitude)*pow(2.0, Double(zoom))))
    }

    /// The tile row of a latitude at zoom 0, which is always `0` inside the
    /// world. Currently not used; see ``tileY(_:withZoom:)``.
    static func tileY(_ latitude: Double) -> Int {
        Int(floor(projectedLatitude(latitude)))
    }

    /// The tile row that contains a latitude at a zoom level.
    static func tileY(_ latitude: Double, withZoom zoom: Int) -> Int {
        Int(floor(projectedLatitude(latitude)*pow(2.0, Double(zoom))))
    }

    /// Returns the highest zoom level at which a world rectangle fits into a
    /// view of `scaledSize` pixels, at most ``maxZoom``.
    ///
    /// The result is not limited to ``minZoom``. Returns ``maxZoom`` for a
    /// rectangle with zero height.
    static func getZoomToFit(worldRect: CGRect, scaledSize: CGSize) -> Int{
        if worldRect.size.height == 0{
            return maxZoom
        }
        let scaleDiff = min(scaledSize.width/worldRect.size.width, scaledSize.height/worldRect.size.height)
        return World.maxZoom + min(0, zoomLevelAtUpScale(scale: scaleDiff))
    }
    
}
