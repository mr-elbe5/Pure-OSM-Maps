/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation

@Observable class VisibleTrack: NSObject{
    
    static var shared = VisibleTrack()
    
    var trackpoints: [Trackpoint] = []
    
    func reset(){
        trackpoints.removeAll()
    }
    
    func setTrack(_ track: Track){
        reset()
        trackpoints.append(contentsOf: track.trackpoints)
    }
    
    func addTrackpoint(_ trackpoint: Trackpoint){
        trackpoints.append(trackpoint)
    }
    
}
