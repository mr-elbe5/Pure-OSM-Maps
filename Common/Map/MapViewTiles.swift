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
    
    var layers: [Layer] = []
    private var loading: Set<String> = []
    
    func loadTileImages() {
        for layer in layers where layer.isVisible {
            for tile in layer.tiles where tile.imageData == nil && !loading.contains(tile.id) {
                let layerId = layer.id
                let tileId = tile.id
                let fileUrl = tile.fileUrl
                let tileUrl = tile.tileUrl
                loading.insert(tileId)
                Task {
                    defer { loading.remove(tileId) }
                    guard let data = await TileProvider.shared.loadData(fileUrl: fileUrl, tileUrl: tileUrl) else { return }
                    // re-find after the await: layers/tiles may have been rebuilt meanwhile
                    guard let l = layers.firstIndex(where: { $0.id == layerId }),
                          let t = layers[l].tiles.firstIndex(where: { $0.id == tileId }) else { return }
                    layers[l].tiles[t].imageData = data
                }
            }
        }
    }
}
