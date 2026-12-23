/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation

/// Loads map tile images and manages the on-disk tile cache.
///
/// `TileProvider` is the single access point for tile image data. It uses a
/// *cache-first* strategy: a tile is read from the local file system if present,
/// otherwise it is downloaded from the tile server and written to the cache
/// for later (offline) use.
///
/// ## Cache layout
/// Tiles are stored below ``BasePaths/tileDirURL`` (`Documents/tiles`), with one
/// subdirectory per tile source:
///
///     Documents/tiles/<tileSource.name>/<tile shortDescription>.png
///
/// The file URL for a tile is computed by the caller (see `MapTile` / `TileData`),
/// so this class does not need to know about tile coordinates or zoom levels.
///
/// ## Usage
/// - `MapViewModel` and `TrackImageCreator` call ``loadData(fileUrl:tileUrl:)``
///   to get tiles for display or for rendering track images.
/// - `TileDownloadOperation` (preloading) calls ``fetch(request:tries:)`` directly.
/// - `MapSettingsView` calls ``tileSourcesChanged()`` and ``resetTileDirectories()``
///   when the user edits tile sources or clears the cache.
///
/// The network and file methods are `nonisolated` and can be called from any
/// concurrency context.
class TileProvider{

    /// The shared instance used throughout the app.
    static var shared = TileProvider()

    init(){
    }

    /// Returns the image data for a single tile, preferring the local cache.
    ///
    /// If a file exists at `fileUrl`, its contents are returned without any network
    /// access. Otherwise the tile is downloaded from `tileUrl` (with retries, see
    /// ``fetch(request:tries:)``), and on success it is saved to `fileUrl`
    /// before it is returned.
    ///
    /// - Parameters:
    ///   - fileUrl: The location of the tile in the local cache.
    ///   - tileUrl: The remote URL of the tile on the tile server.
    /// - Returns: The tile image data (usually PNG), or `nil` if the tile is not
    ///   cached and could not be downloaded.
    nonisolated func loadData(fileUrl: URL, tileUrl: URL) async -> Data? {
        if let fileData = FileManager.default.contents(atPath: fileUrl.path) {
            return fileData
        }
        let request = URLRequest(url: tileUrl, cachePolicy: .reloadIgnoringCacheData, timeoutInterval: 20.0)
        guard let data = await fetch(request: request) else { return nil }
        saveFile(data: data, fileUrl: fileUrl)
        return data
    }

    /// Downloads data for a request and retries on errors that may be temporary.
    ///
    /// Retry behavior:
    /// - HTTP `200`: the data is returned immediately.
    /// - HTTP `4xx`: client errors (e.g. tile not found, access denied) are
    ///   permanent, so `nil` is returned without retrying.
    /// - Cancellation (`URLError.cancelled` or a cancelled task): `nil` is returned
    ///   without retrying.
    /// - Any other status or error (e.g. `5xx`, timeout, no connection): the
    ///   request is retried after a 1 second delay, up to 3 attempts in total.
    ///
    /// The data is **not** written to the cache. Use ``loadData(fileUrl:tileUrl:)``
    /// for cached access.
    ///
    /// - Parameters:
    ///   - request: The request to send.
    ///   - tries: The number of the current attempt. Callers should use the
    ///     default value of `1`; it is incremented by the recursive retry.
    /// - Returns: The response body, or `nil` if all attempts failed.
    nonisolated func fetch(request: URLRequest, tries: Int = 1) async -> Data? {
        do {
            //print("loading tile from \(request.url!)")
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse {
                if http.statusCode == 200 { return data }
                if (400..<500).contains(http.statusCode) {
                    print("loading tile from \(request.url!) failed: \(http.statusCode)")
                    return nil }
            }
        } catch let error as URLError where error.code == .cancelled {
            return nil
        } catch {
            print("Failed:", error)
        }
        if tries >= 3 || Task.isCancelled { return nil }
        do { try await Task.sleep(for: .seconds(1)) } catch { return nil }
        return await fetch(request: request, tries: tries + 1)
    }

    /// Writes tile data to the cache and creates missing parent directories.
    ///
    /// The file is written atomically, so a partly written tile is never
    /// read from the cache. Errors are logged and otherwise ignored, because a
    /// failed cache write only means the tile will be downloaded again later.
    ///
    /// - Parameters:
    ///   - data: The tile image data.
    ///   - fileUrl: The target location in the tile cache.
    nonisolated func saveFile(data: Data, fileUrl: URL){
        do {
            try FileManager.default.createDirectory(at: fileUrl.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            try data.write(to: fileUrl, options: .atomic)
        } catch {
            print("Saving tile:", error.localizedDescription)
        }
    }

    /// Updates the cache directories after the list of tile sources has changed.
    ///
    /// Call this after adding or selecting tile sources, so that each source
    /// has its cache directory.
    func tileSourcesChanged(){
        assertTileDirectories()
    }

    /// Deletes the whole tile cache for all sources and creates empty
    /// directories for the current tile sources.
    func resetTileDirectories(){
        FileManager.default.deleteFile(url: BasePaths.tileDirURL)
        assertTileDirectories()
    }

    /// Makes sure that a cache directory exists for every base map and overlay
    /// tile source.
    func assertTileDirectories(){
        TileSources.shared.assertTileDirs()
        OverlayTileSources.shared.assertTileDirs()
    }

    /// Deletes all cached tile files in a directory, e.g. the cache of a single
    /// tile source.
    ///
    /// - Parameter dirURL: The directory whose files are deleted.
    func deleteTiles(dirURL: URL){
        let count = FileManager.default.deleteAllFiles(dirURL: dirURL)
        print("TileProvider \(count) tiles deleted")
    }

}

