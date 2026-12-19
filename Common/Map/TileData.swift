/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation

/// The coordinates of a tile used for preloading, without image data.
///
/// Unlike ``MapTile``, it has no tile source, so the same tile list can be
/// checked against any source. It is a class so that ``present`` can be
/// updated in place inside a ``TileDataGrid``.
class TileData: Codable{

    /// Placeholder tile at zoom 0.
    static var zero = TileData(zoom: 0, x: 0, y: 0)

    init(zoom: Int, x: Int, y: Int) {
        self.zoom = zoom
        self.x = x
        self.y = y
    }

    /// Zoom level.
    var zoom: Int
    /// Tile column.
    var x: Int
    /// Tile row.
    var y: Int
    /// Whether the tile is cached. Set by ``TileDataBlock/checkExistingTiles(tileSource:)``.
    var present: Bool = false

    /// `<zoom>-<x>-<y>`, used as the cache file name.
    var shortDescription : String{
        "\(zoom)-\(x)-\(y)"
    }

    /// The tile's location in the cache for a tile source.
    func fileUrl(tileSource: TileSource) -> URL{
        BasePaths.tileDirURL.appendingPathComponent(tileSource.name).appendingPathComponent("\(shortDescription).png")
    }
    
    /// Returns whether the tile is cached for a tile source.
    func exists(tileSource: TileSource) -> Bool{
        FileManager.default.fileExists(atPath: fileUrl(tileSource: tileSource).path)
    }
    
}

/// One row of tiles.
typealias TileDataList = [TileData]

/// A rectangular block of tiles at one zoom level, indexed as `grid[row][column]`.
typealias TileDataGrid = [[TileData]]

extension TileDataGrid{

    /// Creates a grid with all tiles from `minX...maxX` and `minY...maxY`
    /// (inclusive) at a zoom level.
    init(minX: Int, maxX: Int, minY: Int, maxY: Int, zoom: Int){
        self.init()
        var count = 0
        for y in minY...maxY{
            var line = TileDataList()
            for x in minX...maxX{
                line.append(TileData(zoom: zoom, x: x, y: y))
                count += 1
            }
            append(line)
        }
        //print("created grid of \(count) tiles")
    }
    
    /// The number of tiles in the grid.
    var size: Int{
        if !isEmpty{
            return count * self[0].count
        }
        return 0
    }

    /// Returns the tile at a position in the grid.
    ///
    /// - Important: `x` and `y` are indices into the grid starting at 0, not
    ///   tile coordinates.
    func get(x: Int, y: Int) -> TileData{
        self[y][x]
    }
    
}

/// All tiles covering a bounding box over a range of zoom levels.
///
/// ``grids`` holds one ``TileDataGrid`` per zoom level, from ``minZoom`` to
/// ``maxZoom``. The number of tiles grows by about 4× with each zoom level.
struct TileDataBlock: Codable{

    /// Western bound in degrees.
    var minLon: Double = 0
    /// Eastern bound in degrees.
    var maxLon: Double = 0
    /// Southern bound in degrees.
    var minLat: Double = 0
    /// Northern bound in degrees.
    var maxLat: Double = 0
    /// The lowest zoom level.
    var minZoom: Int = 0
    /// The highest zoom level.
    var maxZoom: Int = 0
    /// One grid per zoom level; `grids[0]` is ``minZoom``.
    var grids = [TileDataGrid]()

    /// The total number of tiles over all zoom levels.
    var size: Int{
        var count = 0
        for grid in grids{
            if !grid.isEmpty{
                count += grid.size
            }
        }
        return count
    }
    
    init(){
    }
    
    /// Sets the bounds and zoom range and builds the grids.
    mutating func setup(minZoom: Int, maxZoom: Int, minLon: Double, maxLon: Double, minLat: Double, maxLat: Double){
        self.minZoom = minZoom
        self.maxZoom = maxZoom
        self.minLon = minLon
        self.maxLon = maxLon
        self.minLat = minLat
        self.maxLat = maxLat
        setupGrids()
    }
    
    /// Changes the zoom range and rebuilds the grids. All `present` flags are reset.
    mutating func update(minZoom: Int, maxZoom: Int){
        self.minZoom = minZoom
        self.maxZoom = maxZoom
        setupGrids()
    }
    
    /// Builds one grid per zoom level from the bounds. Tile rows count south,
    /// so the northern bound gives the lowest row.
    private mutating func setupGrids(){
        grids.removeAll()
        for z in minZoom...maxZoom{
            let minX = World.tileX(minLon, withZoom: z)
            let minY = World.tileY(maxLat, withZoom: z)
            let maxX = World.tileX(maxLon, withZoom: z)
            let maxY = World.tileY(minLat, withZoom: z)
            let grid = TileDataGrid(minX: minX, maxX: maxX, minY: minY, maxY: maxY, zoom: z)
            grids.append(grid)
        }
    }
    
    /// Intended to return the highest zoom level whose grid has fewer than
    /// `num / 2` tiles.
    ///
    /// - Warning: The loop range `grids.count - 1...0` is invalid when there is
    ///   more than one grid and crashes at runtime. Currently not used.
    func getMaxZoomForTileNumber(_ num: Int) -> Int{
        if !grids.isEmpty{
            for  i in grids.count - 1...0{
                if 2*grids[i].size < num{
                    return minZoom + i
                }
            }
        }
        return 0
    }
    
    /// Checks the cache for every tile, updates its `present` flag, and counts
    /// the cached tiles.
    ///
    /// This reads the file system once per tile, so it can be slow for large regions.
    ///
    /// - Parameter tileSource: The source whose cache is checked.
    /// - Returns: The number of cached tiles.
    func checkExistingTiles(tileSource: TileSource) -> Int{
        var count : Int = 0
        for grid in grids{
            for line in grid{
                for tile in line{
                    tile.present = tile.exists(tileSource: tileSource)
                    if (tile.present){
                        count += 1
                    }
                }
            }
        }
        return count
    }
    
    /// Counts the tiles marked as `present`, without checking the file system.
    func getExistingTiles() -> Int{
        var count : Int = 0
        for grid in grids{
            for line in grid{
                for tile in line{
                    if tile.present{
                        count += 1
                    }
                }
            }
        }
        return count
    }
    
}
