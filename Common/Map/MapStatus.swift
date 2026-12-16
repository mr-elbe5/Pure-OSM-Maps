/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation

@Observable class MapStatus: Identifiable, Codable{
    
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
    var currentLocationOffset: CGSize = .zero
    
    private var scaledWorldCenterPoint: CGPoint{
        World.scaledPoint(centerCoordinate, downScale: downScale)
    }
    
    var coordinateRegion: CoordinateRegion{
        let scaledCenter = World.scaledPoint(centerCoordinate, downScale: downScale)
        let topLeft = CGPoint(x: scaledCenter.x - viewSize.width/2, y: scaledCenter.y - viewSize.height/2)
        let bottomRight = CGPoint(x: scaledCenter.x + viewSize.width/2, y: scaledCenter.y + viewSize.height/2)
        return CoordinateRegion(topLeft: World.coordinate(scaledPoint: topLeft, downScale: downScale), bottomRight: World.coordinate(scaledPoint: bottomRight, downScale: downScale))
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
    
    func setCenterCoordinate(_ coordinate: CLLocationCoordinate2D){
        centerCoordinate = coordinate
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
            // +1 for base layer
            if !MapViewModel.shared.hasLayersFromSettings(){
                updateType = .complete
            }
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
            //print("update type: \(updateType.rawValue)")
        }
        centerTile.setOffset(offsetX: tileOffsetX, offsetY: tileOffsetY)
        //print("center tile offsets: \(centerTile.offsetX),\(centerTile.offsetY)")
        if updateType == .offset{
            for i in 0..<MapViewModel.shared.layers.count{
                for j in 0..<MapViewModel.shared.layers[i].tiles.count{
                    MapViewModel.shared.layers[i].tiles[j].changeOffset(by: offsetDiff)
                }
            }
        }
        else{
            loadTiles(updateType: updateType)
        }
    }
    
    func loadTiles(updateType: UpdateType){
        var layers: [MapViewModel.Layer] = []
        switch updateType{
        case .complete:
            let tiles = getTiles(tileSource: Settings.shared.tileSource)
            let layer = MapViewModel.Layer(tileSource: Settings.shared.tileSource, tiles: tiles)
            layers.append(layer)
            for i in 0..<Settings.shared.overlayTileSources.count{
                let tiles = getTiles(tileSource: Settings.shared.overlayTileSources[i])
                let layer = MapViewModel.Layer(tileSource: Settings.shared.overlayTileSources[i], tiles: tiles)
                layers.append(layer)
            }
        case .recycle:
            let tiles = getTiles(tileSource: Settings.shared.tileSource, recycleFromLayer: 0)
            let layer = MapViewModel.Layer(tileSource: Settings.shared.tileSource, tiles: tiles)
            layers.append(layer)
            for i in 0..<Settings.shared.overlayTileSources.count{
                let tiles = getTiles(tileSource: Settings.shared.overlayTileSources[i], recycleFromLayer: i+1)
                let layer = MapViewModel.Layer(tileSource: Settings.shared.overlayTileSources[i], tiles: tiles)
                layers.append(layer)
            }
        default:
            break
        }
        MapViewModel.shared.layers = layers
        MapViewModel.shared.loadTileImages()
    }
    
    func refresh(){
        loadTiles(updateType: .complete)
    }
    
    private func getTiles(tileSource: TileSource, recycleFromLayer: Int = -1) -> MapTileList{
        var list = MapTileList()
        //print("view size: \(viewSize.width),\(viewSize.height)")
        let xextra = Int(floor(viewSize.width / World.tileExtent / 2)) + 2
        let yextra = Int(floor(viewSize.height / World.tileExtent / 2)) + 2
        //print("extras: \(xextra),\(yextra)")
        for y in -yextra..<yextra + 1 {
            for x in -xextra..<xextra + 1 {
                let tileX = centerTile.x + x
                let tileY = centerTile.y + y
                var tile: MapTile? = nil
                if recycleFromLayer != -1, let oldTile = MapViewModel.shared.layers[recycleFromLayer].tiles.getTileByCoordinate(x: tileX, y: tileY){
                    tile = oldTile
                }
                else{
                    tile = MapTile(zoom: zoom, x: centerTile.x + x, y: centerTile.y + y, tileSource: tileSource)
                }
                tile!.setOffset(offsetX: centerTile.offsetX + CGFloat(x)*World.tileExtent, offsetY: centerTile.offsetY + CGFloat(y)*World.tileExtent)
                //print("tile offset: \(tile!.offsetX),\(tile!.offsetY)")
                list.append(tile!)
            }
        }
        return list
    }
    
    func updateCurrentLocationOffset(){
        let scaledWorldPoint = World.scaledPoint(centerCoordinate, downScale: downScale)
        let scaledLocationWorldPoint = World.scaledPoint(LocationStatus.shared.coordinate, downScale: downScale)
        currentLocationOffset = CGSize(width: scaledLocationWorldPoint.x - scaledWorldPoint.x, height: scaledLocationWorldPoint.y - scaledWorldPoint.y)
    }
    
    func setZoom(_ zoom: Int){
        //print("setZoom \(zoom)")
        downScale = World.downScaleFromWorld(to: zoom)
        //print("scale is \(scale)")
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
    
    func moveToCurrentLocation(){
        moveToCoordinate(LocationStatus.shared.coordinate)
    }
    
    func moveToCoordinate(_ coordinate: CLLocationCoordinate2D){
        setCenterCoordinate(coordinate)
        updateTiles()
        updateCurrentLocationOffset()
    }
    
    func moveBy(offset: CGSize){
        var scaledCenterPoint = World.scaledPoint(centerCoordinate, downScale: downScale)
        scaledCenterPoint.x -= offset.width
        scaledCenterPoint.y -= offset.height
        let coordinate = World.coordinate(scaledPoint: scaledCenterPoint, downScale: downScale)
        moveToCoordinate(coordinate)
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


