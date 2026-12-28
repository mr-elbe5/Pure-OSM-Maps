/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation

/// The projection of a track preview image: which part of the world it shows
/// and at which zoom.
///
/// Used by ``TrackImageCreator`` to render the image and by views to map
/// between image pixels and trackpoints, so both always agree.
struct PreviewGeometry{

    /// The image size in pixels.
    let size: CGSize
    let zoom: Int
    let downScale: CGFloat
    /// The view area in scaled (pixel) world coordinates at ``zoom``.
    let scaledWorldViewRect: CGRect
    /// The world area shown in the image.
    let worldViewRect: CGRect

    /// The share of the image the track may use, leaving a margin at the edges.
    static let usableShare: CGFloat = 0.9

    /// Computes the geometry for a square image of ``Track/previewSize``
    /// pixels at the highest zoom that fits all trackpoints.
    /// Returns `nil` for an empty list or an empty view area.
    init?(trackpoints: TrackpointList){
        guard let boundingTrackRect = trackpoints.boundingMapRect else { return nil }
        let size = CGSize(width: Track.previewSize, height: Track.previewSize)
        let zoom = Self.zoomToFit(worldRect: boundingTrackRect, size: size)
        let downScale = World.downScaleFromWorld(to: zoom)
        let centerPoint = World.scaledPoint(boundingTrackRect.centerCoordinate, downScale: downScale)
        let scaledWorldViewRect = CGRect(x: centerPoint.x - size.width/2, y: centerPoint.y - size.height/2, width: size.width, height: size.height)
        let worldViewRect = World.worldRect(scaledRect: scaledWorldViewRect, downScale: downScale)
        if worldViewRect.isEmpty{
            return nil
        }
        self.size = size
        self.zoom = zoom
        self.downScale = downScale
        self.scaledWorldViewRect = scaledWorldViewRect
        self.worldViewRect = worldViewRect
    }

    /// The highest zoom at which `worldRect` fits into the usable part of an
    /// image of `size` pixels, at most ``World/maxZoom``.
    ///
    /// Unlike ``World/getZoomToFit(worldRect:scaledSize:)`` this does not add
    /// an extra zoom level, so the whole rectangle is always inside the image.
    static func zoomToFit(worldRect: CGRect, size: CGSize) -> Int{
        let extent = max(worldRect.width, worldRect.height)
        if extent <= 0{
            // a single point or identical points
            return World.maxZoom
        }
        let usable = min(size.width, size.height) * usableShare
        // at maxZoom one world unit is one pixel, so this is the upscale from world to image
        let scale = usable / extent
        return World.maxZoom + min(0, World.zoomLevelAtUpScale(scale: scale))
    }

    /// The position of a coordinate in the image, in pixels.
    func imagePoint(_ coordinate: CLLocationCoordinate2D) -> CGPoint{
        let mapPoint = CGPoint(coordinate)
        return CGPoint(x: (mapPoint.x - worldViewRect.minX)*downScale, y: (mapPoint.y - worldViewRect.minY)*downScale)
    }

    /// The index of the trackpoint drawn closest to an image position (in
    /// pixels), or `nil` for an empty list.
    func nearestTrackpointIndex(to imagePoint: CGPoint, in trackpoints: TrackpointList) -> Int?{
        var nearestIndex: Int? = nil
        var minDistance = CGFloat.greatestFiniteMagnitude
        for (idx, trackpoint) in trackpoints.enumerated(){
            let p = self.imagePoint(trackpoint.coordinate)
            let dx = p.x - imagePoint.x
            let dy = p.y - imagePoint.y
            let distance = dx*dx + dy*dy
            if distance < minDistance{
                minDistance = distance
                nearestIndex = idx
            }
        }
        return nearestIndex
    }

}

/// Renders the preview image of a track: the map tiles around it with the
/// track drawn on top (iOS only).
///
/// The image is a square of ``Track/previewSize`` pixels. The zoom level is the
/// highest one at which the whole track fits. Tiles come from the current base
/// map through ``TileProvider``, so missing tiles are downloaded and cached.
class TrackImageCreator{

    /// Creates the preview image of a track and saves it as JPEG at
    /// ``Track/previewURL``.
    ///
    /// Tiles are loaded one after another, so this can take a while when they
    /// are not cached. Tiles that fail to load are left blank.
    ///
    /// - Parameter track: The track to render.
    /// - Returns: `false` if the track has no points, the view area is empty,
    ///   or the file could not be saved; otherwise `true`.
    @discardableResult
    static func createImage(track: Track) async -> Bool{
        guard let geometry = PreviewGeometry(trackpoints: track.trackpoints) else {
            return false
        }
        let size = geometry.size
        print("creating tile list")
        let drawTileList: [TileData] = await getTiles(size: size, zoom: geometry.zoom, downScale: geometry.downScale, scaledWorldViewRect: geometry.scaledWorldViewRect)
        print("created tile list")
        let renderer = UIGraphicsImageRenderer(size: size)
        let img = renderer.image(){ ctx in
            for drawTile in drawTileList{
                drawTile.draw()
            }
            drawTrack(track: track, ctx: ctx.cgContext, geometry: geometry)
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
    
    /// Loads all tiles that overlap the image area, with their draw position
    /// in the image.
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
                var drawTile = TileData(zoom: zoom, x: x, y: y, tileSource: MapSources.shared.tileSource, drawRect: drawRect)
                await drawTile.loadImage()
                drawTileList.append(drawTile)
            }
        }
        return drawTileList
    }
    
    /// Draws the track as an orange line, converting each trackpoint from world
    /// coordinates to image coordinates.
    private static func drawTrack(track: Track, ctx: CGContext, geometry: PreviewGeometry) {
        if !track.trackpoints.isEmpty{
            let drawPoints = track.trackpoints.map { geometry.imagePoint($0.coordinate) }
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
    
    /// A tile to draw into the preview image.
    ///
    /// Not related to the module-level `TileData` used for preloading.
    struct TileData{

        let zoom: Int
        let x: Int
        let y: Int
        let tileSource: TileSource
        /// Where the tile is drawn in the image, in pixels.
        let drawRect: CGRect
        /// The image data, or `nil` until loaded or if loading failed.
        var imageData: Data? = nil

        /// The download URL, built from the source's URL template.
        var tileUrl: URL{
            URL(string: tileSource.templateUrl.replacingOccurrences(of: "{z}", with: String(zoom)).replacingOccurrences(of: "{x}", with: String(x)).replacingOccurrences(of: "{y}", with: String(y)))!
        }
        
        /// The location of the tile in the cache.
        var fileUrl: URL{
            BasePaths.tileDirURL.appendingPathComponent(tileSource.name).appendingPathComponent("\(shortDescription).png")
        }
        
        var shortDescription : String{
            "\(zoom)-\(x)-\(y)"
        }
        
        /// Loads the image data from the cache or the network.
        mutating func loadImage() async{
            imageData = await TileProvider.shared.loadData(fileUrl: fileUrl, tileUrl: tileUrl)
        }
        
        /// Draws the tile into the current graphics context. Does nothing if
        /// there is no image data.
        func draw(){
            if let imageData = imageData, let image = UIImage(data: imageData){
                image.draw(in: drawRect)
            }
        }
        
    }
    
}




