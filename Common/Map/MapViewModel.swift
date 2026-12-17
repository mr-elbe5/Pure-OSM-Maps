/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation

@Observable class MapViewModel{
    
    static var shared = MapViewModel()
    
    var layers: [Layer] = []
    var currentLocationOffset: CGSize = .zero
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
    
    func hasSameLayers(otherModel: MapViewModel) -> Bool{
        if layers.count != otherModel.layers.count{
            return false
        }
        for i in 0..<layers.count{
            if layers[i].tileSource != otherModel.layers[i].tileSource{
                return false
            }
        }
        return true
    }
    
    func hasLayersFromSettings() -> Bool{
        if layers.count != Settings.shared.overlayTileSources.count + 1{
            return false
        }
        if layers.count > 1{
            for i in 0..<Settings.shared.overlayTileSources.count{
                if layers[i + 1].tileSource != Settings.shared.overlayTileSources[i]{
                    return false
                }
            }
        }
        return true
    }
    
}
