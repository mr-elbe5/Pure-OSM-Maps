/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation

/// The current map viewport (center and zoom), and the logic that decides
/// which tiles are needed.
///
/// ## Coordinate system
/// Positions are computed in *world coordinates* (see ``World``): the
/// Web Mercator plane in pixels at ``World/maxZoom``. Dividing by ``downScale``
/// gives *scaled* coordinates, the pixels at the current zoom level. Screen
/// positions are scaled coordinates relative to the scaled map center.
///
/// ## Tile updates
/// When the viewport changes, ``updateTiles()`` uses the cheapest of three
/// update types:
/// - **offset**: same center tile, zoom and sources. The existing tiles are
///   only moved.
/// - **recycle**: same zoom and sources, but a new center tile. A new tile set
///   is built, reusing tiles (and their image data) from the current layers.
/// - **complete**: zoom, base map or overlays changed. All tiles are rebuilt.
///
/// The resulting layers go to ``MapViewModel``, which loads the images.
///
/// ## Persistence
/// Only the zoom (as ``downScale``) and the center coordinate are saved, with
/// ``StatusManager`` under ``storeKey``.
@Observable class MapStatus: Identifiable, Codable{

    /// The key under which the status is saved by ``StatusManager``.
    static var storeKey = "mapstatus"

    /// The app-wide map status.
    static var shared = MapStatus()

    /// Replaces ``shared`` with the saved status, if there is one. Called at app start.
    static func load(){
        if let status : MapStatus = StatusManager.shared.getCodable(key: MapStatus.storeKey){
            shared = status
        }
    }

    /// How much work a tile update needs. See the class documentation.
    enum UpdateType: String{
        /// Rebuild all layers and tiles.
        case complete
        /// Build a new tile set, reusing existing tiles where possible.
        case recycle
        /// Only move the existing tiles.
        case offset
    }

    enum CodingKeys: String, CodingKey {
        case downScale
        case latitude
        case longitude
    }

    /// The factor between world coordinates and scaled coordinates at the
    /// current zoom (see ``World/downScaleFromWorld(to:)``).
    private var downScale : CGFloat = World.downScaleFromWorld(to: MapDefaults.startZoom)
    /// The current zoom level, derived from ``downScale``.
    private var zoom: Int{
        World.zoomLevelAtDownScale(downScale)
    }
    /// The coordinate at the center of the map view.
    private var centerCoordinate: CLLocationCoordinate2D = MapDefaults.startLocation.coordinate
    /// The size of the map view in points.
    private var viewSize: CGSize = .zero
    /// The tile that contains the map center, with its offset from the center.
    private var centerTile: MapTile = .zero
    /// The position of the current location relative to the map center, in
    /// points. Used to place the location marker.
    var currentLocationOffset: CGSize = .zero

    /// The visual magnification of the map on top of the zoom level, between
    /// ``minMagnification`` and ``maxMagnification``. Set by pinch gestures and
    /// kept after the gesture ends. Not saved.
    private(set) var magnification: CGFloat = 1.0
    /// The map magnification at gesture magnification `1.0`: the
    /// magnification at the start of the pinch, halved or doubled on every
    /// zoom switch during the gesture, because the gesture value keeps
    /// counting from the start of the pinch.
    private var gestureStartMagnification: CGFloat = 1.0
    /// Whether a pinch gesture is in progress.
    private var isMagnifying = false
    /// The view size the current tile grid was built for.
    private var tileGridSize: CGSize = .zero

    /// At this magnification the zoom switches one level up.
    static let maxMagnification: CGFloat = 2.0
    /// At this magnification the zoom switches one level down.
    static let minMagnification: CGFloat = 0.5

    /// The view size in scaled coordinates that must be covered by tiles.
    /// Larger than ``viewSize`` while the map is shrunk by a pinch.
    private var effectiveViewSize: CGSize{
        let factor = min(magnification, 1.0)
        return CGSize(width: viewSize.width / factor, height: viewSize.height / factor)
    }

    /// The map center in scaled coordinates.
    private var scaledWorldCenterPoint: CGPoint{
        World.scaledPoint(centerCoordinate, downScale: downScale)
    }

    /// The geographic area currently visible in the map view.
    var coordinateRegion: CoordinateRegion{
        let scaledCenter = World.scaledPoint(centerCoordinate, downScale: downScale)
        let visibleWidth = viewSize.width / magnification
        let visibleHeight = viewSize.height / magnification
        let topLeft = CGPoint(x: scaledCenter.x - visibleWidth/2, y: scaledCenter.y - visibleHeight/2)
        let bottomRight = CGPoint(x: scaledCenter.x + visibleWidth/2, y: scaledCenter.y + visibleHeight/2)
        return CoordinateRegion(topLeft: World.coordinate(scaledPoint: topLeft, downScale: downScale), bottomRight: World.coordinate(scaledPoint: bottomRight, downScale: downScale))
    }

    /// Creates a status centered on ``MapDefaults/startLocation`` at
    /// ``MapDefaults/startZoom``.
    init(){
        centerCoordinate = MapDefaults.startLocation.coordinate
    }

    /// Decodes a saved status. Missing values fall back to the defaults.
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
    
    /// Returns the current scale factor between world and scaled coordinates.
    func getDownScale() -> CGFloat{
        downScale
    }

    /// Returns the size of the map view in points.
    func getViewSize() -> CGSize{
        viewSize
    }

    /// Returns the coordinate at the center of the map view.
    func getCenterCoordinate() -> CLLocationCoordinate2D{
        centerCoordinate
    }

    /// Sets the map center without updating the tiles. Use
    /// ``moveToCoordinate(_:)`` to move the map visibly.
    func setCenterCoordinate(_ coordinate: CLLocationCoordinate2D){
        centerCoordinate = coordinate
    }

    /// Updates the tiles for a new view size, e.g. after a rotation.
    /// Ignored for a zero size or an unchanged size.
    func updateViewSize(_ size: CGSize){
        if size.equalTo(.zero) || size.equalTo(viewSize){
            return
        }
        viewSize = size
        updateTiles()
    }
    
    /// Recomputes the center tile and updates the tiles of all layers for the
    /// current center, zoom and view size.
    ///
    /// The center tile is the one whose area contains the map center. Its offset
    /// is the distance from the map center to the tile's center, in points.
    /// All other tiles are placed relative to it. See ``UpdateType`` for how
    /// much work is done.
    func updateTiles(){
        var updateType: UpdateType = .complete
        if centerTile.tileSource == MapSources.shared.tileSource && centerTile.zoom == zoom{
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
            centerTile = MapTile(zoom: zoom, x: centerX, y: centerY, tileSource: MapSources.shared.tileSource)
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
    
    /// Builds new layers (base map first, then overlays from the settings),
    /// passes them to ``MapViewModel`` and starts loading the tile images.
    ///
    /// - Parameter updateType: `.complete` creates all tiles new, `.recycle`
    ///   reuses matching tiles from the current layers. `.offset` does nothing.
    func loadTiles(updateType: UpdateType){
        var layers: [MapViewModel.Layer] = []
        let overlaySources = MapSources.shared.activeOverlaySources
        switch updateType{
        case .complete:
            let tiles = getTiles(tileSource: MapSources.shared.tileSource)
            let layer = MapViewModel.Layer(tileSource: MapSources.shared.tileSource, tiles: tiles)
            layers.append(layer)
            for i in 0..<overlaySources.count{
                let tiles = getTiles(tileSource: overlaySources[i])
                let layer = MapViewModel.Layer(tileSource: overlaySources[i], tiles: tiles)
                layers.append(layer)
            }
        case .recycle:
            let tiles = getTiles(tileSource: MapSources.shared.tileSource, recycleFromLayer: 0)
            let layer = MapViewModel.Layer(tileSource: MapSources.shared.tileSource, tiles: tiles)
            layers.append(layer)
            for i in 0..<overlaySources.count{
                let tiles = getTiles(tileSource: overlaySources[i], recycleFromLayer: i+1)
                let layer = MapViewModel.Layer(tileSource: overlaySources[i], tiles: tiles)
                layers.append(layer)
            }
        default:
            break
        }
        MapViewModel.shared.layers = layers
        MapViewModel.shared.loadTileImages()
    }
    
    /// Rebuilds all layers, e.g. after the tile sources changed in the settings.
    func refresh(){
        loadTiles(updateType: .complete)
    }

    /// Returns the tiles for one layer: a grid around the center tile that
    /// covers the view (enlarged while the map is shrunk by a pinch, see
    /// ``effectiveViewSize``) plus a margin of two tiles on each side.
    ///
    /// - Parameters:
    ///   - tileSource: The source of the new tiles.
    ///   - recycleFromLayer: The index of the current layer to reuse tiles from,
    ///     or `-1` to create all tiles new.
    private func getTiles(tileSource: TileSource, recycleFromLayer: Int = -1) -> MapTileList{
        var list = MapTileList()
        let gridSize = effectiveViewSize
        tileGridSize = gridSize
        //print("view size: \(viewSize.width),\(viewSize.height)")
        let xextra = Int(floor(gridSize.width / World.tileExtent / 2)) + 2
        let yextra = Int(floor(gridSize.height / World.tileExtent / 2)) + 2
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
    
    /// Recomputes ``currentLocationOffset`` from the current location and the
    /// map center.
    func updateCurrentLocationOffset(){
        let scaledWorldPoint = World.scaledPoint(centerCoordinate, downScale: downScale)
        let scaledLocationWorldPoint = World.scaledPoint(LocationStatus.shared.coordinate, downScale: downScale)
        currentLocationOffset = CGSize(width: scaledLocationWorldPoint.x - scaledWorldPoint.x, height: scaledLocationWorldPoint.y - scaledWorldPoint.y)
    }
    
    /// Sets the zoom level and updates the tiles and the location marker.
    /// The value is not checked against ``World/minZoom`` and
    /// ``World/maxZoom``, and it is not saved.
    func setZoom(_ zoom: Int){
        //print("setZoom \(zoom)")
        downScale = World.downScaleFromWorld(to: zoom)
        //print("scale is \(scale)")
        updateTiles()
        // The offset is in scaled coordinates, so it changes with the zoom
        updateCurrentLocationOffset()
    }
    
    /// Zooms in one level, up to ``World/maxZoom``, and saves the status.
    func zoomIn(){
        if zoom < World.maxZoom{
            setZoom(zoom + 1)
            save()
        }
    }
    
    /// Zooms out one level, down to ``World/minZoom``, and saves the status.
    func zoomOut(){
        if zoom > World.minZoom{
            setZoom(zoom - 1)
            save()
        }
    }
    
    /// Centers the map on the current location from ``LocationStatus``.
    func moveToCurrentLocation(){
        moveToCoordinate(LocationStatus.shared.coordinate)
    }
    
    /// Centers the map on a coordinate and updates the tiles and the location marker.
    func moveToCoordinate(_ coordinate: CLLocationCoordinate2D){
        setCenterCoordinate(coordinate)
        updateTiles()
        updateCurrentLocationOffset()
    }

    /// Sets the zoom level, centers the map on a coordinate, and updates the
    /// tiles and the location marker.
    ///
    /// Unlike ``zoomIn()`` and ``zoomOut()``, the zoom is not limited to
    /// ``World/minZoom``…``World/maxZoom`` and the status is not saved.
    func moveToCoordinateAtZoom(_ coordinate: CLLocationCoordinate2D, zoom: Int){
        downScale = World.downScaleFromWorld(to: zoom)
        setCenterCoordinate(coordinate)
        updateTiles()
        updateCurrentLocationOffset()
    }
    
    /// Updates ``magnification`` from the value of a pinch gesture.
    ///
    /// The map is scaled visually around the view center. When the
    /// magnification reaches ``maxMagnification`` (or ``minMagnification``), the
    /// zoom switches one level up (or down) and the magnification is halved
    /// (or doubled), so the visible map stays the same. At ``World/maxZoom`` and
    /// ``World/minZoom`` the magnification is limited instead.
    ///
    /// - Parameter gestureMagnification: The magnification of the gesture,
    ///   relative to its start.
    func updateMagnification(_ gestureMagnification: CGFloat){
        if !isMagnifying{
            // Continue from the magnification left by the previous gesture
            isMagnifying = true
            gestureStartMagnification = magnification
        }
        var value = gestureMagnification * gestureStartMagnification
        var zoomChanged = false
        if value >= MapStatus.maxMagnification{
            if zoom < World.maxZoom{
                downScale = World.downScaleFromWorld(to: zoom + 1)
                gestureStartMagnification /= 2
                value /= 2
                zoomChanged = true
            }
            else{
                value = MapStatus.maxMagnification
            }
        }
        else if value <= MapStatus.minMagnification{
            if zoom > World.minZoom{
                downScale = World.downScaleFromWorld(to: zoom - 1)
                gestureStartMagnification *= 2
                value *= 2
                zoomChanged = true
            }
            else{
                value = MapStatus.minMagnification
            }
        }
        magnification = value
        if zoomChanged{
            updateTiles()
            updateCurrentLocationOffset()
        }
        else{
            extendTileGridIfNeeded()
        }
    }

    /// Ends a pinch gesture. The ``magnification`` is kept; the next gesture
    /// continues from it. Saves the status.
    func endMagnification(){
        isMagnifying = false
        save()
    }

    /// Rebuilds the tile grid, reusing existing tiles, if the map is shrunk
    /// so far that the current grid no longer covers the view.
    private func extendTileGridIfNeeded(){
        let needed = effectiveViewSize
        if needed.width <= tileGridSize.width && needed.height <= tileGridSize.height{
            return
        }
        if centerTile.zoom == zoom && MapViewModel.shared.hasLayersFromSettings(){
            loadTiles(updateType: .recycle)
        }
        else{
            loadTiles(updateType: .complete)
        }
    }

    /// Moves the map by a screen distance, e.g. from a drag gesture.
    ///
    /// The content moves with the finger, so the center moves in the
    /// opposite direction.
    ///
    /// - Parameter offset: The distance in screen points. It is divided by
    ///   ``magnification`` so the map follows the finger while pinched.
    func moveBy(offset: CGSize){
        var scaledCenterPoint = World.scaledPoint(centerCoordinate, downScale: downScale)
        scaledCenterPoint.x -= offset.width / magnification
        scaledCenterPoint.y -= offset.height / magnification
        let coordinate = World.coordinate(scaledPoint: scaledCenterPoint, downScale: downScale)
        moveToCoordinate(coordinate)
    }
    
    /// Saves the center and zoom with ``StatusManager``.
    func save(){
        StatusManager.shared.saveCodable(key: MapStatus.storeKey, value: self)
    }

}


