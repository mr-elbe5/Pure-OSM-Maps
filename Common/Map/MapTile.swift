/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation

/// A single map tile as displayed by the map view.
///
/// Tiles use the standard OSM "slippy map" scheme: at zoom level `z` the world
/// is a grid of `2^z × 2^z` tiles of 256×256 pixels (``World/tileExtent``), with
/// `x` counting east and `y` counting south from the top-left corner.
///
/// Besides its coordinates, a tile stores its image data once loaded, and its
/// position on screen as an offset from the view center.
struct MapTile: Identifiable{

    /// Placeholder tile at zoom 0 of the default source.
    static let zero = MapTile(zoom: 0, x: 0, y: 0, tileSource: .defaultTileSource)

    /// Same as ``TileProvider/tileSourcesChanged()``.
    /// - Note: Currently not used.
    static func tileSourcesChanged(){
        assertTileDirectories()
    }
    
    /// Same as ``TileProvider/resetTileDirectories()``.
    /// - Note: Currently not used.
    static func resetTileDirectories(){
        FileManager.default.deleteFile(url: BasePaths.tileDirURL)
        assertTileDirectories()
    }
    
    /// Same as ``TileProvider/assertTileDirectories()``.
    static func assertTileDirectories(){
        TileSources.shared.assertTileDirs()
        OverlayTileSources.shared.assertTileDirs()
    }
    
    /// Same as ``TileProvider/deleteTiles(dirURL:)``.
    /// - Note: Currently not used.
    static func deleteTiles(dirURL: URL){
        let count = FileManager.default.deleteAllFiles(dirURL: dirURL)
        print("MapTile \(count) tiles deleted")
    }
    
    /// Tile column, counting east from 0.
    let x: Int
    /// Tile row, counting south from 0.
    let y: Int
    /// Zoom level (``World/minZoom`` to ``World/maxZoom``).
    let zoom: Int
    /// The source the tile is loaded from.
    let tileSource: TileSource

    /// The image data (usually PNG), or `nil` until loaded by ``MapViewModel``.
    var imageData : Data? = nil

    /// Horizontal position of the tile's center relative to the view center, in points.
    var offsetX: CGFloat = 0.0
    /// Vertical position of the tile's center relative to the view center, in points.
    var offsetY: CGFloat = 0.0

    /// Unique across sources, e.g. `osm-14-8710-5741`.
    var id: String { "\(tileSource.name)-\(zoom)-\(x)-\(y)" }

    /// The tile's location in the cache: `tiles/<source name>/<zoom>-<x>-<y>.png`.
    var fileUrl: URL{
        BasePaths.tileDirURL.appendingPathComponent(tileSource.name).appendingPathComponent("\(shortDescription).png")
    }
    
    /// Whether the tile is in the cache.
    var fileExists: Bool{
        FileManager.default.fileExists(atPath: fileUrl.path)
    }
    
    /// The download URL, made by replacing `{z}`, `{x}` and `{y}` in the
    /// source's ``TileSource/templateUrl``.
    ///
    /// - Important: Crashes if the template does not make a valid URL.
    var tileUrl: URL{
        URL(string: tileSource.templateUrl.replacingOccurrences(of: "{z}", with: String(zoom)).replacingOccurrences(of: "{x}", with: String(x)).replacingOccurrences(of: "{y}", with: String(y)))!
    }
    
    /// `<zoom>-<x>-<y>`, used as the cache file name.
    var shortDescription : String{
        "\(zoom)-\(x)-\(y)"
    }
    
    init(zoom: Int, x: Int, y: Int, tileSource: TileSource){
        self.zoom = zoom
        self.x = x
        self.y = y
        self.tileSource = tileSource
    }
    
    /// Sets the tile's position relative to the view center.
    mutating func setOffset(offsetX: CGFloat, offsetY: CGFloat){
        self.offsetX = offsetX
        self.offsetY = offsetY
    }
    
    /// Moves the tile by a delta, e.g. while the map is dragged.
    mutating func changeOffset(by delta: CGSize){
        self.offsetX += delta.width
        self.offsetY += delta.height
    }
    
    /// Returns whether the tile has the given column and row. Zoom and source
    /// are not compared.
    func equalsByCoordinates(x: Int, y: Int) -> Bool{
        return self.x == x && self.y == y
    }
    
}

extension MapViewModel {
    
    /// The tiles of one tile source (the base map or an overlay) for the
    /// current view.
    struct Layer: Identifiable {
        var id: String { tileSource.name }
        /// The source of all tiles in this layer.
        let tileSource: TileSource
        /// Opacity used when drawing the layer.
        var opacity: Double = 1.0
        /// Whether the layer is drawn and its tiles are loaded.
        var isVisible = true
        /// The tiles that cover the view, plus a margin.
        var tiles: MapTileList = []
    }
    
}

/// A list of tiles, e.g. the tiles of one layer.
typealias MapTileList = [MapTile]

extension MapTileList{

    /// Returns the first tile with the given column and row, or `nil`.
    func getTileByCoordinate(x: Int, y: Int) -> MapTile?{
        self.first(where: {$0.equalsByCoordinates(x: x, y: y)})
    }
    
}

/// A list of tile lists.
typealias MapTileLists = [MapTileList]

