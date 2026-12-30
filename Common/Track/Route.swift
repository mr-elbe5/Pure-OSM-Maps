/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation

/// A route for navigation and control: the blueprint that a
/// recorded track can be compared with.
///
/// The route is taken from a track in the track list (recorded or imported
/// from GPX). On iOS it is set with the map button in the track list; it can
/// also be uploaded to the Watch (`trackUpload`), where it is set by
/// `PhoneConnector`. ``MapTopLayer`` draws it in orange below the currently
/// recorded track, which is kept separately in ``TrackRecorder``.
@Observable class Route: Codable{
    
    /// The key under which the route is saved by ``StatusManager``.
    static var storeKey = "route"

    /// The app-wide route.
    static var shared = Route()
    
    /// Replaces ``shared`` with the saved route if any, and shows it if it
    /// has points. Called at app start.
    static func load(){
        if let data: Route = StatusManager.shared.getCodable(key: storeKey){
            print("got route")
            data.isVisible = !data.isEmpty
            shared = data
        }
    }
    
    /// Saves route with ``StatusManager``. Errors are only logged.
    func save(){
        if StatusManager.shared.saveCodable(key: Self.storeKey, value: self){
            print("saved route")
        }
        else{
            print("could not save route to StatusManager")
        }
    }
    
    private enum CodingKeys: String, CodingKey {
        case trackpoints
        case isVisible
        case distance
        case upDistance
        case downDistance
    }

    /// The points of the route, in order.
    var trackpoints: [Trackpoint] = []
    /// The bounding region of all trackpoints.
    var coordinateRegion : CoordinateRegion? = nil
    /// The center of ``coordinateRegion``.
    var centerCoordinate : CLLocationCoordinate2D? = nil
    /// should be shown on map
    var isVisible: Bool = false
    /// Horizontal length in meters.
    var distance : CGFloat
    /// Total climb in meters.
    var upDistance : CGFloat
    /// Total descent in meters.
    var downDistance : CGFloat
    
    var isEmpty: Bool{
        trackpoints.isEmpty
    }
    
    init(){
        distance = 0
        upDistance = 0
        downDistance = 0
    }
    
    /// Decodes a saved route. Missing values get defaults
    /// The center coordinate is only restored if its latitude is not `0`.
    required init(from decoder: Decoder) throws {
        let values: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        trackpoints = try values.decodeIfPresent(MapPointList.self, forKey: .trackpoints) ?? MapPointList()
        isVisible = try values.decodeIfPresent(Bool.self, forKey: .isVisible) ?? false
        distance = try values.decodeIfPresent(CGFloat.self, forKey: .distance) ?? 0
        upDistance = try values.decodeIfPresent(CGFloat.self, forKey: .upDistance) ?? 0
        downDistance = try values.decodeIfPresent(CGFloat.self, forKey: .downDistance) ?? 0
        if coordinateRegion == nil{
            updateCoordinateRegion()
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(trackpoints, forKey: .trackpoints)
        try container.encode(isVisible, forKey: .isVisible)
        try container.encode(distance, forKey: .distance)
        try container.encode(upDistance, forKey: .upDistance)
        try container.encode(downDistance, forKey: .downDistance)
    }
    
    /// Recomputes ``coordinateRegion`` and ``centerCoordinate`` from the trackpoints.
    func updateCoordinateRegion(){
        coordinateRegion = trackpoints.coordinateRegion
        centerCoordinate = coordinateRegion?.center
    }

    /// Removes the route from the map.
    func reset(){
        trackpoints.removeAll()
        coordinateRegion = nil
        centerCoordinate = nil
    }

    /// Uses the points of a track as route, replacing the current one, and
    /// shows it.
    func setTrack(_ track: Track){
        reset()
        trackpoints.append(contentsOf: track.trackpoints)
        distance = track.distance
        upDistance = track.upDistance
        downDistance = track.downDistance
        updateCoordinateRegion()
        isVisible = true
    }

    /// Centers the map on the route and zooms so that it fits the view.
    /// Does nothing if the route has no points.
    func moveMapToRoute(){
        if let coordinate = centerCoordinate, let rect = coordinateRegion?.worldRect{
            MapStatus.shared.moveToCoordinateAtZoom(coordinate, zoom: World.getZoomToFit(worldRect: rect, scaledSize: MapStatus.shared.getViewSize()))
        }
    }

    /// The route as compact JSON for sending to the Watch. Timestamps are
    /// left out, as a route doesn't need them, to keep the message small.
    func toTransferJSON() -> String?{
        let route = Route()
        route.trackpoints = trackpoints.map {
            Trackpoint(coordinate: $0.coordinate, altitude: $0.altitude)
        }
        guard let data = try? JSONEncoder().encode(route) else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

}
