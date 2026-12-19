/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The top layer of the map: draws the visible track and handles drag gestures.
///
/// The view is placed over the tile layers in `MainView` (iOS) and
/// `WatchMainView` (watchOS).
///
/// - The trackpoints of ``VisibleTrack`` are converted to scaled world
///   coordinates and drawn as a yellow line relative to the map center.
/// - Dragging moves the map with ``MapStatus/moveBy(offset:)`` and turns off
///   following the current location.
struct MapTopLayer: View{

    @State var mapStatus = MapStatus.shared
    @State var trackStatus = VisibleTrack.shared

    /// The drag translation at the last change, used to compute the
    /// difference to the next one.
    @State private var lastOffset = CGSize.zero

    var body: some View{
        Canvas { context, size in
            if !trackStatus.trackpoints.isEmpty{
                var points = [CGPoint]()
                let scaledCenterPoint = World.scaledPoint(mapStatus.getCenterCoordinate(), downScale: mapStatus.getDownScale())
                let originX: Double = scaledCenterPoint.x - size.width/2.0
                let originY: Double = scaledCenterPoint.y - size.height/2.0
                for point in trackStatus.trackpoints{
                    let pnt = World.scaledPoint(point.coordinate, downScale: mapStatus.getDownScale())
                    let cgpnt = CGPoint(x: pnt.x - originX, y: pnt.y - originY)
                    points.append(cgpnt)
                }
                var path = Path()
                path.addLines(points)
                context.stroke(path, with: .color(.yellow), lineWidth: 3)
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

