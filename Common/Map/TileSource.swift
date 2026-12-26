/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation

/// A tile server that provides base map tiles.
///
/// A source is defined by a URL template with `{z}`, `{x}` and `{y}`
/// placeholders (see ``MapTile/tileUrl``). Its ``name`` is also the name of its
/// cache directory, so it must be unique and usable as a file name.
///
/// The list of available sources is ``TileSources/shared``. The selected
/// source is `Settings.shared.tileSource`.
class TileSource: Codable, Identifiable, Hashable{

    /// Two sources are equal if they have the same ``templateUrl`` and ``name``.
    static func == (lhs: TileSource, rhs: TileSource) -> Bool {
        lhs.templateUrl == rhs.templateUrl && lhs.name == rhs.name
    }

    /// The standard OpenStreetMap tiles.
    static var osmSource: TileSource = TileSource(name: "osm", displayName: "OpenStreetMap", templateUrl: "https://tile.openstreetmap.org/{z}/{x}/{y}.png")
    /// Topographic tiles from the Elbe5 server.
    static var elbe5TopoSource: TileSource = TileSource(name: "elbe5Topo", displayName: "Elbe5 Topo", templateUrl: "https://tiles.elbe5.de/topo/{z}/{x}/{y}.png")
    /// OpenTopoMap tiles.
    static var openTopoSource: TileSource = TileSource(name: "openTopo", displayName: "Open Topomap", templateUrl: "https://a.tile.opentopomap.org/{z}/{x}/{y}.png")

    /// The fallback source. It cannot be removed from ``TileSources``.
    static var defaultTileSource: TileSource = TileSource.osmSource
    
    static func checkURL(_ url: URL) async -> Bool {
        do{
            let request = URLRequest(url: url, cachePolicy: .reloadIgnoringCacheData, timeoutInterval: 10.0)
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse {
                if http.statusCode == 200, !data.isEmpty {
                    return true
                }
            }
        }
        catch{
        }
        return false
    }

    enum CodingKeys: String, CodingKey {
        case name
        case displayName
        case templateUrl
    }

    /// Unique identifier, also used as the cache directory name.
    var name: String
    /// The name shown to the user.
    var displayName: String
    /// The tile URL with `{z}`, `{x}` and `{y}` placeholders.
    var templateUrl: String

    /// The cache directory of this source: `Documents/tiles/<name>`.
    var tileDirURL: URL{
        BasePaths.tileDirURL.appendingPathComponent(name)
    }

    init(name: String, displayName: String, templateUrl: String){
        self.name = name
        self.displayName = displayName
        self.templateUrl = templateUrl
    }
    
    required init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        try self.name = values.decode(String.self, forKey: .name)
        try self.displayName = values.decode(String.self, forKey: .displayName)
        try self.templateUrl = values.decode(String.self, forKey: .templateUrl)
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(displayName, forKey: .displayName)
        try container.encode(templateUrl, forKey: .templateUrl)
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(name)
    }
    
    /// Creates the cache directory if it does not exist.
    func assertTileDir(){
        FileManager.default.assertDirectory(url: tileDirURL)
    }

    /// Deletes the cache directory and all cached tiles of this source.
    func removeTileDir(){
        FileManager.default.deleteFile(url: tileDirURL)
    }
}

/// The list of available base map sources.
typealias TileSources = Array<TileSource>

extension TileSources{

    /// The key under which the list is saved by ``StatusManager``.
    static var storeKey = "tileSources"

    /// The app-wide list of sources. Starts with the built-in sources until
    /// ``load()`` is called.
    static var shared: TileSources = [.osmSource, .elbe5TopoSource, .openTopoSource]

    /// Loads the saved list into ``shared``, if there is one, and makes sure
    /// every source has a cache directory. Called at app start.
    static func load(){
        if let list : TileSources = StatusManager.shared.getCodable(key: TileSources.storeKey){
            shared = list
        }
        else{
            print("no saved data available for tile sources")
        }
        shared.assertTileDirs()
    }
    
    /// Replaces ``shared`` with the built-in sources and saves it.
    /// Cache directories of removed sources are not deleted.
    static func setDefaults(){
        shared = [.osmSource, .elbe5TopoSource, .openTopoSource]
        shared.save()
    }

    /// Makes sure every source has a cache directory and saves the list.
    func save(){
        assertTileDirs()
        StatusManager.shared.saveCodable(key: Self.storeKey, value: self)
        print("tile sources saved")
    }
    
    /// The names of all sources, in list order.
    var names: Array<String>{
        var list = Array<String>()
        for i in 0..<count{
            list.append(self[i].name)
        }
        return list
    }

    /// The display names of all sources, in list order.
    var displayNames: Array<String>{
        var list = Array<String>()
        for i in 0..<count{
            list.append(self[i].displayName)
        }
        return list
    }

    /// Returns the source with the given name, or `nil`.
    func getByName(_ name: String) -> TileSource?{
        for i in 0..<count{
            if self[i].name == name{
                return self[i]
            }
        }
        return nil
    }
    
    /// Returns the source with the given URL template, or `nil`.
    func getByUrl(_ url: String) -> TileSource?{
        for i in 0..<count{
            if self[i].templateUrl == url{
                return self[i]
            }
        }
        return nil
    }
    
    /// Creates missing cache directories for all sources.
    func assertTileDirs(){
        for i in 0..<count{
            self[i].assertTileDir()
        }
    }

    /// Deletes the cache directories of all sources.
    func removeTileDirs(){
        for i in 0..<count{
            self[i].removeTileDir()
        }
    }
    
    /// Removes a source and deletes its cached tiles.
    ///
    /// The default source cannot be removed. If the removed source is the
    /// selected one, the selection switches to the default source.
    mutating func remove(_ tileSource: TileSource){
        if tileSource != .defaultTileSource{
            for i in 0..<count{
                if self[i] == tileSource{
                    self.remove(at: i)
                    tileSource.removeTileDir()
                    break
                }
            }
            if Settings.shared.tileSource == tileSource{
                Settings.shared.tileSource = .defaultTileSource
            }
            save()
        }
    }
    
}
