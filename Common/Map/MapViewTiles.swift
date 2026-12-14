/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation
import OSLog

@Observable class MapViewTiles{
    
    static var shared = MapViewTiles()
    
    var mapTiles: MapTileList = MapTileList(tileSource: Settings.shared.tileSource, tiles: [])
    var overlayTiles1: MapTileList? = nil
    var overlayTiles2: MapTileList? = nil
    
    init(){
    }
    
    private var loading: Set<String> = []
    
    func loadTileImages() {
        for tile in mapTiles.tiles where tile.imageData == nil {
            let id = tile.id
            loading.insert(id)
            let fileUrl = tile.fileUrl
            let tileUrl = tile.tileUrl
            Task {
                defer { loading.remove(id) }
                print("loading map tile \(tile.shortDescription)")
                guard let data = await TileProvider.shared.loadData(fileUrl: fileUrl, tileUrl: tileUrl) else { return }
                if let index = mapTiles.tiles.firstIndex(where: { $0.id == id }) {
                    mapTiles.tiles[index].imageData = data
                }
            }
        }
        if overlayTiles1 != nil{
            for tile in overlayTiles1!.tiles where tile.imageData == nil {
                let id = tile.id
                loading.insert(id)
                let fileUrl = tile.fileUrl
                let tileUrl = tile.tileUrl
                Task {
                    defer { loading.remove(id) }
                    print("loading overlay tile \(tile.shortDescription)")
                    guard let data = await TileProvider.shared.loadData(fileUrl: fileUrl, tileUrl: tileUrl) else { return }
                    if let index = overlayTiles1!.tiles.firstIndex(where: { $0.id == id }) {
                        overlayTiles1!.tiles[index].imageData = data
                    }
                }
            }
        }
        if overlayTiles2 != nil{
            for tile in overlayTiles2!.tiles where tile.imageData == nil {
                let id = tile.id
                loading.insert(id)
                let fileUrl = tile.fileUrl
                let tileUrl = tile.tileUrl
                Task {
                    defer { loading.remove(id) }
                    print("loading overlay tile \(tile.shortDescription)")
                    guard let data = await TileProvider.shared.loadData(fileUrl: fileUrl, tileUrl: tileUrl) else { return }
                    if let index = overlayTiles2!.tiles.firstIndex(where: { $0.id == id }) {
                        overlayTiles2!.tiles[index].imageData = data
                    }
                }
            }
        }
    }
    
}

