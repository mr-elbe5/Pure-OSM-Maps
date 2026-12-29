/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation

/// A route prepared for navigation and control: the blueprint that a
/// recorded track can be compared with.
///
/// The route is taken from a track in the track list (recorded or imported
/// from GPX). On iOS it is set with the map button in the track list; it can
/// also be uploaded to the Watch (`trackUpload`), where it is set by
/// `PhoneConnector`. ``MapTopLayer`` draws it in orange below the currently
/// recorded track, which is kept separately in ``TrackRecorder``.
@Observable class PreparedRoute: Codable{
    
    /// The key under which the route is saved by ``StatusManager``.
    static var storeKey = "preparedRoute"

    /// The app-wide prepared route.
    static var shared = PreparedRoute()
    
    /// Replaces ``shared`` with the saved route if any, and shows it if it
    /// has points. Called at app start.
    static func load(){
        if let data: PreparedRoute = StatusManager.shared.getCodable(key: storeKey){
            print("got prepared route")
            data.isVisible = !data.isEmpty
            shared = data
        }
    }
    
    /// Saves route with ``StatusManager``. Errors are only logged.
    func save(){
        if StatusManager.shared.saveCodable(key: Self.storeKey, value: self){
            print("saved prepared route")
        }
        else{
            print("could not save prepared route to StatusManager")
        }
    }
    
    private enum CodingKeys: String, CodingKey {
        case trackpoints
        case isVisible
    }

    /// The points of the route, in order.
    var trackpoints: [Trackpoint] = []
    /// The bounding region of all trackpoints.
    var coordinateRegion : CoordinateRegion? = nil
    /// The center of ``coordinateRegion``.
    var centerCoordinate : CLLocationCoordinate2D? = nil
    /// should be shown on map
    var isVisible: Bool = false
    
    var isEmpty: Bool{
        trackpoints.isEmpty
    }
    
    init(){
    }
    
    /// Decodes a saved route. Missing values get defaults
    /// The center coordinate is only restored if its latitude is not `0`.
    required init(from decoder: Decoder) throws {
        let values: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        trackpoints = try values.decodeIfPresent(MapPointList.self, forKey: .trackpoints) ?? MapPointList()
        isVisible = try values.decodeIfPresent(Bool.self, forKey: .isVisible) ?? false
        if coordinateRegion == nil{
            updateCoordinateRegion()
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(trackpoints, forKey: .trackpoints)
        try container.encode(isVisible, forKey: .isVisible)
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
        updateCoordinateRegion()
        isVisible = true
    }

    /// Takes over the points of another route, e.g. one received from the
    /// phone, and shows it. ``shared`` is updated in place, so views holding
    /// it stay current.
    func update(from other: PreparedRoute){
        trackpoints = other.trackpoints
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
        let route = PreparedRoute()
        route.trackpoints = trackpoints.map {
            Trackpoint(coordinate: $0.coordinate, altitude: $0.altitude)
        }
        guard let data = try? JSONEncoder().encode(route) else {
            return nil
        }
        return String(data: data, encoding: .utf8)
    }

}
