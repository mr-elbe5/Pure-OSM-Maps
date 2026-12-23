/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation

/// The trackpoints currently drawn on the map by ``MapTopLayer``.
///
/// This is either a saved track chosen in the track list, or the track being
/// recorded, which grows point by point through ``TrackRecorder``.
@Observable class VisibleTrack: NSObject{

    /// The app-wide visible track.
    static var shared = VisibleTrack()

    /// The points to draw, in order.
    var trackpoints: [Trackpoint] = []

    /// Removes the track from the map.
    func reset(){
        trackpoints.removeAll()
    }

    /// Shows a track on the map, replacing the current one.
    func setTrack(_ track: Track){
        reset()
        trackpoints.append(contentsOf: track.trackpoints)
    }

    /// Adds a point to the end of the visible track.
    func addTrackpoint(_ trackpoint: Trackpoint){
        trackpoints.append(trackpoint)
    }
    
}
