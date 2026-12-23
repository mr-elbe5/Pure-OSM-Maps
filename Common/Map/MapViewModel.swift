/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation

/// Holds the tile layers that the map view displays.
///
/// ``MapStatus`` decides which tiles are needed and sets ``layers``. This model
/// then loads the tile images. Views observe it and redraw when images arrive.
///
/// Layer `0` is always the base map from `Settings.shared.tileSource`.
/// The following layers are the active overlays, in the order of
/// `Settings.shared.overlayTileSources`.
@Observable class MapViewModel{

    /// The shared instance used throughout the app.
    static var shared = MapViewModel()

    /// The displayed layers, base map first.
    var layers: [Layer] = []
    var currentLocationOffset: CGSize = .zero
    /// IDs of tiles that are currently loading, to avoid duplicate requests.
    private var loading: Set<String> = []

    /// Loads the image data for all tiles of the visible layers that don't have
    /// one yet.
    ///
    /// Each tile is loaded in its own task through
    /// ``TileProvider/loadData(fileUrl:tileUrl:)`` (cache first, then network).
    /// Because the layers can be rebuilt while a tile loads, the tile is looked up
    /// again by ID before the data is stored. If it is gone, the data is dropped.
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
    
    /// Returns whether another model has the same tile sources in the same order.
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
    
    /// Returns whether the overlay layers match the overlays in the settings.
    ///
    /// ``MapStatus`` uses this to decide if the existing tiles can be reused.
    /// The base layer is not compared here; ``MapStatus`` checks it separately.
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
