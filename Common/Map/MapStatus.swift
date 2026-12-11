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
    
    enum CodingKeys: String, CodingKey {
        case downScale
        case latitude
        case longitude
    }
    
    var downScale : CGFloat = World.downScaleFromWorld(to: MapDefaults.startZoom)
    var zoom: Int{
        World.zoomLevelAtDownScale(downScale)
    }
    var centerCoordinate: CLLocationCoordinate2D = MapDefaults.startLocation.coordinate
    var viewSize: CGSize = .zero
    var centerTile: MapTile = .zero
    
    var scaledWorldCenterPoint: CGPoint{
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
    
    func getCenterCoordinate() -> CLLocationCoordinate2D{
        centerCoordinate
    }
    
    func updateTiles(){
        let scaledCenterPoint = World.scaledPoint(centerCoordinate, downScale: downScale)
        let centerTileLeft = scaledCenterPoint.x - World.tileExtent/2
        let centerTileTop = scaledCenterPoint.y - World.tileExtent/2
        centerTile = MapTile(zoom: zoom, x: Int(floor(centerTileLeft / World.tileExtent)), y: Int(floor(centerTileTop / World.tileExtent)), tileSource: Settings.shared.tileSource)
        let tileOffsetX = (Double(centerTile.x)*World.tileExtent - scaledCenterPoint.x + World.tileExtent/2)
        let tileOffsetY = (Double(centerTile.y)*World.tileExtent - scaledCenterPoint.y + World.tileExtent/2)
        centerTile.setOffset(offsetX: tileOffsetX, offsetY: tileOffsetY)
        let tiles = getTiles(tileSource: Settings.shared.tileSource)
        MapViewTiles.shared.tiles = tiles
        MapViewTiles.shared.loadTileImages()
    }
    
    private func getTiles(tileSource: TileSource) -> MapTileList{
        var list = MapTileList()
        let xextra = Int(floor(viewSize.width / World.tileExtent / 2)) + 1
        let yextra = Int(floor(viewSize.height - World.tileExtent / 2)) + 1
        var offsetX = centerTile.offsetX - World.tileExtent*CGFloat(xextra)
        var offsetY = centerTile.offsetY - World.tileExtent*CGFloat(yextra)
        for y in -yextra..<yextra + 1 {
            for x in -xextra..<xextra + 1 {
                var tile = MapTile(zoom: zoom, x: x, y: y, tileSource: tileSource)
                tile.setOffset(offsetX: centerTile.offsetX + CGFloat(xextra)*World.tileExtent, offsetY: centerTile.offsetY + CGFloat(yextra)*World.tileExtent)
                list.append(tile)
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
        
    
    func save(){
        StatusManager.shared.saveCodable(key: MapStatus.storeKey, value: self)
    }

}


