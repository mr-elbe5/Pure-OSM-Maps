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
/// On iOS the route is set from a track in the track list (map button) or
/// imported from a GPX file in the status view. The Watch requests the
/// phone's route (`PhoneConnector.requestRoute()`); the phone sends it
/// without timestamps (``toTransferJSON()``).
///
/// On both devices the route is saved with ``StatusManager`` under
/// ``storeKey`` on every change and loaded at app start. ``isVisible`` is
/// set whenever a route is set or loaded. ``MapTopLayer`` draws a visible
/// route in orange below the currently recorded track, which is kept
/// separately in ``TrackRecorder``.
@Observable class Route: Codable{
    
    /// The key under which the route is saved by ``StatusManager``.
    static var storeKey = "route"

    /// The app-wide route.
    static var shared = Route()
    
    /// Replaces ``shared`` with the saved route if any, and shows it if it
    /// has points. Called at app start, before any view holds ``shared``;
    /// later changes must update ``shared`` in place (see ``update(from:)``).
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
    /// Whether the route is drawn on the map.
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
    
    /// Decodes a saved or received route. Missing values get defaults; the
    /// region and center are computed from the trackpoints.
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

    /// Removes the route and its values. The caller saves.
    func reset(){
        trackpoints.removeAll()
        coordinateRegion = nil
        centerCoordinate = nil
        distance = 0
        upDistance = 0
        downDistance = 0
        isVisible = false
    }

    /// Uses the points and values of a track as route, replacing the current
    /// one, and shows it. The caller saves.
    func setTrack(_ track: Track){
        reset()
        trackpoints.append(contentsOf: track.trackpoints)
        distance = track.distance
        upDistance = track.upDistance
        downDistance = track.downDistance
        updateCoordinateRegion()
        isVisible = true
    }

    /// Takes over the points and values of another route, e.g. one received
    /// from the phone, and shows it. ``shared`` is updated in place, because
    /// views keep the instance in `@State`. The caller saves.
    func update(from other: Route){
        trackpoints = other.trackpoints
        distance = other.distance
        upDistance = other.upDistance
        downDistance = other.downDistance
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

    /// The route as compact JSON for sending to the Watch, with its distance
    /// values. Timestamps are left out, as a route doesn't need them, to keep
    /// the message small.
    func toTransferJSON() -> String?{
        let route = Route()
        route.trackpoints = trackpoints.map {
            Trackpoint(coordinate: $0.coordinate, altitude: $0.altitude)
        }
        route.distance = distance
        route.upDistance = upDistance
        route.downDistance = downDistance
        guard let data = try? JSONEncoder().encode(route) else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

}
