/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation

/// The app's storage directories.
///
/// | Directory | Contents | Backed up |
/// |---|---|---|
/// | `Documents/tiles` | Tile cache, one subdirectory per tile source | yes |
/// | `Application Support/status` | Settings and state (see ``StatusManager``) | yes |
/// | `Caches/previews` | Track preview images, can be recreated | no |
struct BasePaths {

    /// The tile cache. See ``TileProvider``.
    static var tileDirURL = URL.documentsDirectory.appendingPathComponent("tiles")
    /// The saved settings and state. See ``StatusManager``.
    static var statusDirURL = URL.applicationSupportDirectory.appendingPathComponent("status")
    /// The track preview images. The system may delete them when space is low.
    static var previewDirURL = URL.cachesDirectory.appendingPathComponent("previews")

    /// Creates all directories if they don't exist. Called at app start,
    /// before anything is loaded.
    ///
    /// Stops at the first failure; later directories are then not created.
    static func initializeDirs() {
        do{
            try FileManager.default.createDirectory(at: URL.applicationSupportDirectory, withIntermediateDirectories: true, attributes: nil)
            print("base dir is: \(URL.applicationSupportDirectory.path)")
            print("cache dir is: \(URL.cachesDirectory.path)")
            try FileManager.default.createDirectory(at: statusDirURL, withIntermediateDirectories: true, attributes: nil)
            //print("status dir is: \(statusDirURL.path)")
            try FileManager.default.createDirectory(at: tileDirURL, withIntermediateDirectories: true, attributes: nil)
            print("tile dir is: \(tileDirURL.path)")
            try FileManager.default.createDirectory(at: previewDirURL, withIntermediateDirectories: true, attributes: nil)
            //print("preview dir is: \(previewDirURL.path)")
        }
        catch{
            print("directories could not be created")
        }
    }
    
}
