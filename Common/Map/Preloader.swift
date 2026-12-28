/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import UIKit
import UniformTypeIdentifiers

/// The state of a ``MapPreloader``.
enum PreloaderStatus{
    /// No download is running.
    case idle
    /// Tiles are being downloaded.
    case downloading
}

/// Downloads all tiles of a region and zoom range in advance for offline use.
///
/// Typical use (see `PreloadView`):
/// 1. Call ``setTileRegion(_:)`` with the region and zoom range. This counts the
///    tiles and checks which are already cached.
/// 2. Call ``startDownload()``. A ``TileDownloadOperation`` is queued for each
///    missing tile, with at most 2 running at the same time.
/// 3. Watch ``existingTiles`` and ``preloadErrors`` to show progress.
/// 4. Call ``cancelDownload()`` to stop.
///
/// Tiles are always loaded for the current base map, `MapSources.shared.tileSource`.
/// Overlays are not preloaded. Sources whose servers forbid bulk downloading,
/// like the OpenStreetMap tile servers, can't be preloaded
/// (see ``TileSource/allowsPreload``).
@Observable class MapPreloader{

    /// The intended maximum number of tiles for one preload.
    /// - Note: Currently not enforced.
    static var maxDownloadTiles = 5000
    /// The intended default upper zoom level for preloading.
    /// - Note: Currently not used.
    static var defaultMaxPreloadZoom : Int = 8

    // state

    /// Whether a download is running.
    var status: PreloaderStatus = .idle

    // map

    /// The region and zoom range to preload.
    var tileRegion = TileRegion()

    /// The queue of the current download, or `nil` before the first download.
    private var tileDownloadQueue : OperationQueue?

    /// The total number of tiles in ``tileRegion``.
    var allPreloadTiles = 0
    /// The number of tiles that are cached, including those downloaded so far.
    var existingTiles = 0
    /// The number of failed downloads in the current run.
    var preloadErrors = 0
    /// The number of queued downloads that have not finished yet. When it
    /// reaches 0, ``status`` goes back to `.idle`.
    private var pendingDownloads = 0

    // tiles

    /// Sets the region to preload and counts the tiles that are already cached.
    ///
    /// A running download is cancelled.
    func setTileRegion(_ tileRegion: TileRegion){
        self.tileRegion = tileRegion
        allPreloadTiles = tileRegion.size
        existingTiles = tileRegion.tiles.checkExistingTiles(tileSource: MapSources.shared.tileSource)
        switch status{
        case .downloading:
            cancelDownload()
        default:
            break
        }
        status = .idle
    }
    
    /// Queues downloads for all tiles of ``tileRegion`` that are not cached.
    ///
    /// The `present` flags set by ``setTileRegion(_:)`` decide which tiles are
    /// missing. When all queued downloads have finished, ``status`` goes back
    /// to `.idle`, so a new download can be started.
    ///
    /// Nothing is downloaded if the base map does not allow preloading
    /// (see ``TileSource/allowsPreload``).
    ///
    /// - Returns: `false` if a download is already running or preloading is
    ///   not allowed, otherwise `true`.
    func startDownload() -> Bool{
        if status != .idle || !MapSources.shared.tileSource.allowsPreload{
            return false
        }
        preloadErrors = 0
        pendingDownloads = 0
        tileDownloadQueue = OperationQueue()
        tileDownloadQueue!.name = "downloadQueue"
        tileDownloadQueue!.maxConcurrentOperationCount = 2
        let tiles = tileRegion.tiles
        status = .downloading
        for z in 0..<tiles.grids.count{
            let grid = tileRegion.tiles.grids[z]
            for y in 0..<grid.count{
                let line = grid[y]
                for x in 0..<line.count{
                    let tile = tiles.grids[z][y][x]
                    if !tile.present{
                        let operation = TileDownloadOperation(tile: MapTile(zoom: tile.zoom, x: tile.x, y: tile.y, tileSource: MapSources.shared.tileSource))
                        operation.delegate = self
                        pendingDownloads += 1
                        tileDownloadQueue!.addOperation(operation)
                    }
                }
            }
        }
        // nothing to download: all tiles are cached already
        if pendingDownloads == 0{
            status = .idle
        }
        return true
    }
    
    /// Cancels all queued downloads and counts the cached tiles again.
    func cancelDownload(){
        tileDownloadQueue?.cancelAllOperations()
        // operations that are already running may still report; ignore them
        tileDownloadQueue = nil
        pendingDownloads = 0
        existingTiles = tileRegion.tiles.checkExistingTiles(tileSource: MapSources.shared.tileSource)
        status = .idle
    }

    /// Counts a finished download and sets ``status`` to `.idle` after the last one.
    private func downloadFinished(){
        guard status == .downloading, pendingDownloads > 0 else { return }
        pendingDownloads -= 1
        if pendingDownloads == 0{
            status = .idle
        }
    }

}

/// Updates the progress counters as tile downloads finish.
extension MapPreloader: DownloadDelegate{

    func downloadSucceeded() {
        existingTiles += 1
        downloadFinished()
    }

    func downloadWithError() {
        preloadErrors += 1
        downloadFinished()
    }

}




    

