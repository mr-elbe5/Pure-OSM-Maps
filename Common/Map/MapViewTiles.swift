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
    
    var tiles: MapTileList = []
    
    init(){
    }
    
    private var loading: Set<UUID> = []
    
    func loadTileImages() {
        for tile in tiles where tile.imageData == nil {
            let id = tile.id
            loading.insert(id)
            let fileUrl = tile.fileUrl
            let tileUrl = tile.tileUrl
            Task {
                defer { loading.remove(id) }
                print("loading tile \(tile.shortDescription)")
                guard let data = await TileProvider.shared.loadData(fileUrl: fileUrl, tileUrl: tileUrl) else { return }
                if let index = tiles.firstIndex(where: { $0.id == id }) {
                    tiles[index].imageData = data
                }
            }
        }
    }
    
}

