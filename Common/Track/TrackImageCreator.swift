/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation

class TrackImageCreator{
    
    @discardableResult
    static func createImage(track: Track) async -> Bool{
        if track.trackpoints.isEmpty{
            return false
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
            return false
        }
        print("creating tile list")
        let drawTileList: [TileData] = await getTiles(size: size, zoom: zoom, downScale: downScale, scaledWorldViewRect: scaledWorldViewRect)
        print("created tile list")
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image(){ ctx in
            for drawTile in drawTileList{
                drawTile.draw()
            }
            drawTrack(track: track, ctx: ctx.cgContext, size: size, zoom: zoom, downScale: downScale, worldViewRect: worldViewRect)
        }
        if let data = img.jpegData(compressionQuality: 0.85){
            _ = FileManager.default.assertDirectoryFor(url: track.previewURL)
            if !FileManager.default.saveFile(data: data, url: track.previewURL){
                print("preview could not be saved at \(track.previewURL)")
                return false
            }
        }
        print("created track preview")
        return true
    }
    
    private static func getTiles(size: CGSize, zoom: Int, downScale: CGFloat, scaledWorldViewRect: CGRect) async -> [TileData]{
        let tileExtent = World.tileExtent
        let minTileX = Int(floor(scaledWorldViewRect.minX/tileExtent))
        let minTileY = Int(floor(scaledWorldViewRect.minY/tileExtent))
        let maxTileX = minTileX + Int(size.width/tileExtent) + 1
        let maxTileY = minTileY + Int(size.height/tileExtent) + 1
        var drawTileList = [TileData]()
        var drawRect = CGRect()
        for x in minTileX...maxTileX{
            for y in Int(minTileY)...maxTileY{
                drawRect = CGRect(x: Double(x)*tileExtent - scaledWorldViewRect.minX, y: Double(y)*tileExtent - scaledWorldViewRect.minY, width: tileExtent, height: tileExtent)
                var drawTile = TileData(zoom: zoom, x: x, y: y, tileSource: Settings.shared.tileSource, drawRect: drawRect)
                await drawTile.loadImage()
                drawTileList.append(drawTile)
            }
        }
        return drawTileList
    }
    
    private static func drawTrack(track: Track, ctx: CGContext, size: CGSize, zoom: Int, downScale: CGFloat, worldViewRect: CGRect) {
        if !track.trackpoints.isEmpty{
            var drawPoints = Array<CGPoint>()
            for idx in 0..<track.trackpoints.count{
                let trackpoint = track.trackpoints[idx]
                let mapPoint = CGPoint(trackpoint.coordinate)
                let drawPoint = CGPoint(x: (mapPoint.x - worldViewRect.minX)*downScale, y: (mapPoint.y - worldViewRect.minY)*downScale)
                //print("drawPoint = \(drawPoint)")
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
    
    struct TileData{
        
        let zoom: Int
        let x: Int
        let y: Int
        let tileSource: TileSource
        let drawRect: CGRect
        var imageData: Data? = nil
        
        var tileUrl: URL{
            URL(string: tileSource.templateUrl.replacingOccurrences(of: "{z}", with: String(zoom)).replacingOccurrences(of: "{x}", with: String(x)).replacingOccurrences(of: "{y}", with: String(y)))!
        }
        
        var fileUrl: URL{
            BasePaths.tileDirURL.appendingPathComponent(tileSource.name).appendingPathComponent("\(shortDescription).png")
        }
        
        var shortDescription : String{
            "\(zoom)-\(x)-\(y)"
        }
        
        mutating func loadImage() async{
            imageData = await TileProvider.shared.loadData(fileUrl: fileUrl, tileUrl: tileUrl)
        }
        
        func draw(){
            if let imageData = imageData, let image = UIImage(data: imageData){
                image.draw(in: drawRect)
            }
        }
        
    }
    
}




