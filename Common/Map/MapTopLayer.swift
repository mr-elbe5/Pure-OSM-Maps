/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The top layer of the map: draws the visible and the recorded track and
/// handles drag gestures.
///
/// The view is placed over the tile layers in `MainView` (iOS) and
/// `WatchMainView` (watchOS).
///
/// - The trackpoints of ``VisibleTrack`` are converted to scaled world
///   coordinates and drawn as a yellow line relative to the map center.
/// - The trackpoints of ``TrackRecorder`` are drawn the same way as an
///   orange line on top.
/// - Dragging moves the map with ``MapStatus/moveBy(offset:)`` and turns off
///   following the current location.
struct MapTopLayer: View{

    @State var mapStatus = MapStatus.shared
    @State var visibleTrack = VisibleTrack.shared
    @State var trackRecorder = TrackRecorder.shared

    /// The drag translation at the last change, used to compute the
    /// difference to the next one.
    @State private var lastOffset = CGSize.zero

    var body: some View{
        Canvas { context, size in
            if !visibleTrack.trackpoints.isEmpty{
                var points = [CGPoint]()
                let scaledCenterPoint = World.scaledPoint(mapStatus.getCenterCoordinate(), downScale: mapStatus.getDownScale())
                let originX: Double = scaledCenterPoint.x - size.width/2.0
                let originY: Double = scaledCenterPoint.y - size.height/2.0
                for point in visibleTrack.trackpoints{
                    let pnt = World.scaledPoint(point.coordinate, downScale: mapStatus.getDownScale())
                    let cgpnt = CGPoint(x: pnt.x - originX, y: pnt.y - originY)
                    points.append(cgpnt)
                }
                var path = Path()
                path.addLines(points)
                context.stroke(path, with: .color(.yellow), lineWidth: 3)
            }
            if !trackRecorder.trackpoints.isEmpty{
                var points = [CGPoint]()
                let scaledCenterPoint = World.scaledPoint(mapStatus.getCenterCoordinate(), downScale: mapStatus.getDownScale())
                let originX: Double = scaledCenterPoint.x - size.width/2.0
                let originY: Double = scaledCenterPoint.y - size.height/2.0
                for point in trackRecorder.trackpoints{
                    let pnt = World.scaledPoint(point.coordinate, downScale: mapStatus.getDownScale())
                    let cgpnt = CGPoint(x: pnt.x - originX, y: pnt.y - originY)
                    points.append(cgpnt)
                }
                var path = Path()
                path.addLines(points)
                context.stroke(path, with: .color(.orange), lineWidth: 3)
            }
        }
        .gesture(DragGesture()
            .onChanged { gesture in
                Settings.shared.followLocation = false
                let dragOffset = gesture.translation
                let diff = CGSize(width: dragOffset.width - lastOffset.width, height: dragOffset.height - lastOffset.height)
                mapStatus.moveBy(offset: diff)
                lastOffset = dragOffset
            }
            .onEnded { _ in
                lastOffset = .zero
            }
        )
    }
    
}

