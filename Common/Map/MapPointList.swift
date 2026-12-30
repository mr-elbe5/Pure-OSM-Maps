/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation

/// A list of map points, e.g. the trackpoints of a track.
///
/// The extension adds selection handling, bounding boxes and nearest-point
/// searches.
typealias MapPointList<T: Mappoint> = [T]

extension MapPointList{

    /// `true` if every point is selected. Also `true` for an empty list.
    var allSelected: Bool{
        get{
            allSatisfy({
                $0.selected
            })
        }
    }
    
    /// `true` if no point is selected.
    var allUnselected: Bool{
        get{
            allSatisfy({
                !$0.selected
            })
        }
    }
    
    /// `true` if at least one point is selected.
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
    
    /// Deselects all points if any point is selected, otherwise selects all.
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
    
    /// The north-west and south-east corners of the smallest box containing all
    /// points, or `nil` for an empty list.
    ///
    /// The box does not handle lists that cross the 180° meridian.
    var boundingCoordinates: (topLeft: CLLocationCoordinate2D, bottomRight: CLLocationCoordinate2D)?{
        get{
            if isEmpty{
                return nil
            }
            var top = self[0].latitude
            var bottom = self[0].latitude
            var left = self[0].longitude
            var right = self[0].longitude
            for i in 1..<count{
                top = Swift.max(top, self[i].latitude)
                bottom = Swift.min(bottom, self[i].latitude)
                left = Swift.min(left, self[i].longitude)
                right = Swift.max(right, self[i].longitude)
            }
            return (topLeft: CLLocationCoordinate2D(latitude: top,longitude: left),
                    bottomRight: CLLocationCoordinate2D(latitude: bottom,longitude: right))
        }
    }
    
    /// The bounding box as a region, or an empty region for an empty list.
    var coordinateRegion: CoordinateRegion{
        if let boundingCoordinates = boundingCoordinates{
            print(boundingCoordinates)
            return CoordinateRegion(topLeft: boundingCoordinates.topLeft, bottomRight: boundingCoordinates.bottomRight)
        }
        return CoordinateRegion()
    }
    
    /// The bounding box in world coordinates (see ``World/worldPoint(coordinate:)``),
    /// or `nil` for an empty list.
    var boundingMapRect: CGRect?{
        if let boundingCoordinates = boundingCoordinates{
            let topLeftPoint: CGPoint = World.worldPoint(coordinate: boundingCoordinates.topLeft)
            let bottomRightPoint: CGPoint = World.worldPoint(coordinate: boundingCoordinates.bottomRight)
            
            return CGRect(x: topLeftPoint.x, y: topLeftPoint.y, width: bottomRightPoint.x - topLeftPoint.x, height: bottomRightPoint.y - topLeftPoint.y)
        }
        return nil
    }
    
    /// Finds the point closest to a coordinate.
    ///
    /// - Parameter coordinate: The reference coordinate.
    /// - Returns: The nearest point and its distance in meters, or `nil` for an
    ///   empty list.
    func findNearestPoint(to coordinate: CLLocationCoordinate2D) -> (Mappoint, Double)? {
        var nearestPoint: Mappoint?
        var minDistance: Double?
        for point in self {
            let distance = point.coordinate.distance(to: coordinate)
            if minDistance == nil || distance < minDistance! {
                nearestPoint = point
                minDistance = distance
            }
        }
        if let tp = nearestPoint, let dist = minDistance {
            return (tp, dist)
        }
        return nil
    }
    
    /// Finds the point recorded closest in time to a date, ignoring points
    /// without a timestamp.
    ///
    /// - Note: The comparison uses the signed time difference (`timestamp` to
    ///   `date`), not the absolute value. Points after `date` have negative
    ///   differences and are therefore preferred.
    ///
    /// - Parameter date: The reference date.
    /// - Returns: The point and the time difference in seconds, or `nil` if no
    ///   point has a timestamp.
    func findClosestPoint(to date: Date) -> (Mappoint, TimeInterval)?{
        var closestPoint: Mappoint?
        var minTimeDiff: TimeInterval?
        for point in self {
            if let timestamp = point.timestamp {
                let diff = timestamp.distance(to: date)
                if minTimeDiff == nil || diff < minTimeDiff! {
                    closestPoint = point
                    minTimeDiff = diff
                }
            }
            
        }
        if let point = closestPoint, let diff = minTimeDiff {
            return (point, diff)
        }
        return nil
    }
    
}
