/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation
import OSLog

class TrackImageCreator{
    
    @discardableResult
    static func createImage(track: Track) -> UIImage?{
        if track.trackpoints.isEmpty{
            return nil
        }
        let size = CGSize(width: Track.previewSize, height: Track.previewSize)
        let boundingTrackRect = track.trackpoints.boundingMapRect!
        let zoom = World.getZoomToFit(worldRect: boundingTrackRect, scaledSize: size)
        let downScale = World.downScaleFromWorld(to: zoom)
        let centerCoordinate = boundingTrackRect.centerCoordinate
        let centerPoint = World.scaledPoint(centerCoordinate, downScale: downScale)
        let scaledWorldViewRect = CGRect(x: centerPoint.x - size.width/2, y: centerPoint.y - size.height/2, width: size.width, height: size.height)
        let worldViewRect = World.worldRect(scaledRect: scaledWorldViewRect, downScale: downScale)
        if worldViewRect.isEmpty{
            return nil
        }
        let drawTileList = DrawTileList.getDrawTiles(size: size, zoom: zoom, downScale: downScale, scaledWorldViewRect: scaledWorldViewRect)
        if !drawTileList.assertDrawTileImages(){
            return nil
        }
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image(){ ctx in
            drawTileList.draw()
            drawTrack(track: track, ctx: ctx.cgContext, size: size, zoom: zoom, downScale: downScale, worldViewRect: worldViewRect)
        }
        if let data = img.jpegData(compressionQuality: 0.85){
            _ = FileManager.default.assertDirectoryFor(url: track.previewURL)
            if !FileManager.default.saveFile(data: data, url: track.previewURL){
                Logger.error("preview could not be saved at \(track.previewURL)")
                return nil
            }
        }
        return img
    }
    
    private static func drawTrack(track: Track, ctx: CGContext, size: CGSize, zoom: Int, downScale: CGFloat, worldViewRect: CGRect) {
        if !track.trackpoints.isEmpty{
            var drawPoints = Array<CGPoint>()
            for idx in 0..<track.trackpoints.count{
                let trackpoint = track.trackpoints[idx]
                let mapPoint = CGPoint(trackpoint.coordinate)
                let drawPoint = CGPoint(x: (mapPoint.x - worldViewRect.minX)*downScale, y: (mapPoint.y - worldViewRect.minY)*downScale)
                //Logger.debug("drawPoint = \(drawPoint)")
                drawPoints.append(drawPoint)
            }
            ctx.beginPath()
            ctx.move(to: drawPoints[0])
            for idx in 1..<drawPoints.count{
                ctx.addLine(to: drawPoints[idx])
            }
            ctx.setStrokeColor(UIColor.systemOrange.cgColor)
            ctx.setLineWidth(3.0)
            ctx.drawPath(using: .stroke)
        }
    }
    
}

