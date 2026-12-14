/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation
import OSLog

class MapStatus: Identifiable, Codable{
    
    static var storeKey = "mapstatus"
    
    static var shared = MapStatus()
    
    static func load(){
        if let status : MapStatus = StatusManager.shared.getCodable(key: MapStatus.storeKey){
            shared = status
        }
    }
    
    enum UpdateType: String{
        case complete
        case recycle
        case offset
    }
    
    enum CodingKeys: String, CodingKey {
        case downScale
        case latitude
        case longitude
    }
    
    private var downScale : CGFloat = World.downScaleFromWorld(to: MapDefaults.startZoom)
    private var zoom: Int{
        World.zoomLevelAtDownScale(downScale)
    }
    private var centerCoordinate: CLLocationCoordinate2D = MapDefaults.startLocation.coordinate
    private var viewSize: CGSize = .zero
    private var centerTile: MapTile = .zero
    
    private var scaledWorldCenterPoint: CGPoint{
        World.scaledPoint(centerCoordinate, downScale: downScale)
    }

    init(){
        centerCoordinate = MapDefaults.startLocation.coordinate
    }

    required init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        downScale = try values.decodeIfPresent(Double.self, forKey: .downScale) ?? World.downScaleFromWorld(to: MapDefaults.startZoom)
        let latitude = try values.decodeIfPresent(Double.self, forKey: .latitude)
        let longitude = try values.decodeIfPresent(Double.self, forKey: .longitude)
        if let latitude = latitude, let longitude = longitude{
            centerCoordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        }
        else {
            centerCoordinate = MapDefaults.startLocation.coordinate
        }
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(downScale, forKey: .downScale)
        try container.encode(centerCoordinate.latitude, forKey: .latitude)
        try container.encode(centerCoordinate.longitude, forKey: .longitude)
    }
    
    func getDownScale() -> CGFloat{
        downScale
    }
    
    func getCenterCoordinate() -> CLLocationCoordinate2D{
        centerCoordinate
    }
    
    func updateViewSize(_ size: CGSize){
        if size.equalTo(.zero) || size.equalTo(viewSize){
            return
        }
        viewSize = size
        updateTiles()
    }
    
    func updateTiles(){
        var updateType: UpdateType = .complete
        if centerTile.tileSource == Settings.shared.tileSource && centerTile.zoom == zoom{
            updateType = .recycle
        }
        //print("center coordinate: \(centerCoordinate.asString)")
        let scaledCenterPoint = World.scaledPoint(centerCoordinate, downScale: downScale)
        let centerTileLeft = scaledCenterPoint.x - World.tileExtent/2
        let centerTileTop = scaledCenterPoint.y - World.tileExtent/2
        let centerX = Int(floor(centerTileLeft / World.tileExtent))
        let centerY = Int(floor(centerTileTop / World.tileExtent))
        let tileOffsetX = (Double(centerX)*World.tileExtent - scaledCenterPoint.x + World.tileExtent/2)
        let tileOffsetY = (Double(centerY)*World.tileExtent - scaledCenterPoint.y + World.tileExtent/2)
        var offsetDiff: CGSize = .zero
        if updateType == .recycle && centerTile.x == centerX && centerTile.y == centerY{
            updateType = .offset
            offsetDiff = CGSize(width: tileOffsetX - centerTile.offsetX, height: tileOffsetY - centerTile.offsetY)
        }
        else{
            centerTile = MapTile(zoom: zoom, x: centerX, y: centerY, tileSource: Settings.shared.tileSource)
        }
        if updateType != .offset{
            print("update type: \(updateType.rawValue)")
        }
        centerTile.setOffset(offsetX: tileOffsetX, offsetY: tileOffsetY)
        //print("center tile offsets: \(centerTile.offsetX),\(centerTile.offsetY)")
        switch updateType{
        case .complete:
            let tiles = getTiles(tileSource: Settings.shared.tileSource, recycle: false)
            MapViewTiles.shared.mapTiles = tiles
            if let overlaySource = Settings.shared.overlayTileSource1{
                let tiles = getTiles(tileSource: overlaySource, recycle: false)
                MapViewTiles.shared.overlayTiles1 = tiles
            }
            else{
                MapViewTiles.shared.overlayTiles1 = nil
            }
            if let overlaySource = Settings.shared.overlayTileSource2{
                let tiles = getTiles(tileSource: overlaySource, recycle: false)
                MapViewTiles.shared.overlayTiles2 = tiles
            }
            else{
                MapViewTiles.shared.overlayTiles2 = nil
            }
            MapViewTiles.shared.loadTileImages()
        case .recycle:
            let tiles = getTiles(tileSource: Settings.shared.tileSource, recycle: true)
            MapViewTiles.shared.mapTiles = tiles
            if let overlaySource = Settings.shared.overlayTileSource1{
                let tiles = getTiles(tileSource: overlaySource, recycle: true)
                MapViewTiles.shared.overlayTiles1 = tiles
            }
            else{
                MapViewTiles.shared.overlayTiles1 = nil
            }
            if let overlaySource = Settings.shared.overlayTileSource2{
                let tiles = getTiles(tileSource: overlaySource, recycle: true)
                MapViewTiles.shared.overlayTiles2 = tiles
            }
            else{
                MapViewTiles.shared.overlayTiles1 = nil
            }
            MapViewTiles.shared.loadTileImages()
        case .offset:
            for i in 0..<MapViewTiles.shared.mapTiles.tiles.count{
                MapViewTiles.shared.mapTiles.tiles[i].changeOffset(by: offsetDiff)
            }
            if MapViewTiles.shared.overlayTiles1 != nil{
                for i in 0..<MapViewTiles.shared.overlayTiles1!.tiles.count{
                    MapViewTiles.shared.overlayTiles1!.tiles[i].changeOffset(by: offsetDiff)
                }
            }
            if MapViewTiles.shared.overlayTiles2 != nil{
                for i in 0..<MapViewTiles.shared.overlayTiles2!.tiles.count{
                    MapViewTiles.shared.overlayTiles2!.tiles[i].changeOffset(by: offsetDiff)
                }
            }
        }
    }
    
    private func getTiles(tileSource: TileSource, recycle: Bool) -> MapTileList{
        var list = MapTileList(tileSource: tileSource)
        //print("view size: \(viewSize.width),\(viewSize.height)")
        let xextra = Int(floor(viewSize.width / World.tileExtent / 2)) + 2
        let yextra = Int(floor(viewSize.height / World.tileExtent / 2)) + 2
        //print("extras: \(xextra),\(yextra)")
        for y in -yextra..<yextra + 1 {
            for x in -xextra..<xextra + 1 {
                let tileX = centerTile.x + x
                let tileY = centerTile.y + y
                var tile: MapTile? = nil
                if recycle, let oldTile = MapViewTiles.shared.mapTiles.getTileByCoordinate(x: tileX, y: tileY){
                    tile = oldTile
                }
                else{
                    tile = MapTile(zoom: zoom, x: centerTile.x + x, y: centerTile.y + y, tileSource: tileSource)
                }
                tile!.setOffset(offsetX: centerTile.offsetX + CGFloat(x)*World.tileExtent, offsetY: centerTile.offsetY + CGFloat(y)*World.tileExtent)
                //print("tile offset: \(tile!.offsetX),\(tile!.offsetY)")
                list.tiles.append(tile!)
            }
        }
        return list
    }
    
    func setZoom(_ zoom: Int){
        //Logger.debug("setZoom \(zoom)")
        downScale = World.downScaleFromWorld(to: zoom)
        //Logger.debug("scale is \(scale)")
        updateTiles()
    }
    
    func zoomIn(){
        if zoom < World.maxZoom{
            setZoom(zoom + 1)
            save()
        }
    }
    
    func zoomOut(){
        if zoom > World.minZoom{
            setZoom(zoom - 1)
            save()
        }
    }
    
    func moveBy(offset: CGSize){
        var scaledCenterPoint = World.scaledPoint(centerCoordinate, downScale: downScale)
        scaledCenterPoint.x -= offset.width
        scaledCenterPoint.y -= offset.height
        centerCoordinate = World.coordinate(scaledPoint: scaledCenterPoint, downScale: downScale)
        //print("moving to coordinate \(centerCoordinate)")
        updateTiles()
    }
        
    func getScreenPoints(_ mappoints: [Mappoint], size: CGSize) -> [CGPoint]{
        var points = [CGPoint]()
        let scaledCenterPoint = World.scaledPoint(centerCoordinate, downScale: downScale)
        let originX: Double = scaledCenterPoint.x - size.width/2.0
        let originY: Double = scaledCenterPoint.y - size.height/2.0
        for point in mappoints{
            let pnt = World.scaledPoint(point.coordinate, downScale: downScale)
            let cgpnt = CGPoint(x: pnt.x - originX, y: pnt.y - originY)
            points.append(cgpnt)
        }
        return points
    }
    
    func save(){
        StatusManager.shared.saveCodable(key: MapStatus.storeKey, value: self)
    }

}


