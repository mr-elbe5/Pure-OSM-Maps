/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

struct TrackCanvas: View{
    
    @State var mapStatus = MapStatus.shared
    @State var trackStatus = TrackStatus.shared
    
    @State private var lastOffset = CGSize.zero
    
    var size: CGSize
    
    var body: some View{
        Canvas { context, size in
            if trackStatus.isTracking, let track = TrackRecorder.shared.track {
                let points = mapStatus.getScreenPoints(track.trackpoints, size: size)
                var path = Path()
                path.addLines(points)
                context.stroke(path, with: .color(.yellow), lineWidth: 3)
            }
        }
    }
    
}

