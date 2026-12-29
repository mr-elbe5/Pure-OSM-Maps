/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The top layer of the map: draws the prepared route and the recorded track
/// and handles drag and pinch gestures.
///
/// The view is placed over the tile layers in `MainView` (iOS) and
/// `WatchMainView` (watchOS).
///
/// - The trackpoints of ``PreparedRoute`` are converted to scaled world
///   coordinates and drawn as an orange line relative to the map center.
/// - The trackpoints of ``TrackRecorder`` are drawn the same way as a
///   yellow line on top.
/// - Both lines are scaled around the view center by
///   ``MapStatus/magnification`` to match the tiles.
/// - Dragging moves the map with ``MapStatus/moveBy(offset:)`` and turns off
///   following the current location.
/// - Pinching (iOS only) magnifies the map with
///   ``MapStatus/updateMagnification(_:)``.
struct MapTopLayer: View{

    @State var mapStatus = MapStatus.shared
    @State var preparedRoute = PreparedRoute.shared
    @State var trackRecorder = TrackRecorder.shared

    /// The drag translation at the last change, used to compute the
    /// difference to the next one.
    @State private var lastOffset = CGSize.zero

    var body: some View{
        #if os(watchOS)
        trackLayer
        #else
        trackLayer
            .simultaneousGesture(MagnifyGesture()
                .onChanged { value in
                    mapStatus.updateMagnification(value.magnification)
                }
                .onEnded { _ in
                    mapStatus.endMagnification()
                }
            )
        #endif
    }

    /// The track canvas with the drag gesture.
    private var trackLayer: some View{
        Canvas { context, size in
            if preparedRoute.isVisible, !preparedRoute.trackpoints.isEmpty{
                let path = trackPath(preparedRoute.trackpoints, size: size)
                context.stroke(path, with: .color(.orange), lineWidth: 3)
            }
            if !trackRecorder.trackpoints.isEmpty{
                let path = trackPath(trackRecorder.trackpoints, size: size)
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

    /// Returns the line through the trackpoints in view coordinates, scaled
    /// around the view center by the current magnification.
    private func trackPath(_ trackpoints: [Trackpoint], size: CGSize) -> Path{
        let downScale = mapStatus.getDownScale()
        let magnification = mapStatus.magnification
        let scaledCenterPoint = World.scaledPoint(mapStatus.getCenterCoordinate(), downScale: downScale)
        var points = [CGPoint]()
        for point in trackpoints{
            let pnt = World.scaledPoint(point.coordinate, downScale: downScale)
            points.append(CGPoint(x: (pnt.x - scaledCenterPoint.x) * magnification + size.width/2.0,
                                  y: (pnt.y - scaledCenterPoint.y) * magnification + size.height/2.0))
        }
        var path = Path()
        path.addLines(points)
        return path
    }

}

