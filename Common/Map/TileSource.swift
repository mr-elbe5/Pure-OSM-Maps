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
/// The lists of available sources are kept in ``MapSources/shared``. The
/// selected base map is `MapSources.shared.tileSource`; overlays are drawn
/// if their ``active`` flag is set.
@Observable class TileSource: Codable, Identifiable, Hashable{

    /// Two sources are equal if they have the same ``templateUrl`` and ``name``.
    static func == (lhs: TileSource, rhs: TileSource) -> Bool {
        lhs.templateUrl == rhs.templateUrl && lhs.name == rhs.name
    }

    enum CodingKeys: String, CodingKey {
        case name
        case displayName
        case templateUrl
        case active
    }

    /// Unique identifier, also used as the cache directory name.
    var name: String
    /// The name shown to the user.
    var displayName: String
    /// The tile URL with `{z}`, `{x}` and `{y}` placeholders.
    var templateUrl: String
    /// Whether the source is in use. For overlays: whether it is drawn
    /// over the base map.
    var active: Bool

    /// Hosts whose tile usage policy forbids bulk downloading. The
    /// OpenStreetMap policy (https://operations.osmfoundation.org/policies/tiles/)
    /// does not allow preloading tiles for offline use.
    static let noPreloadHosts = ["openstreetmap.org"]

    /// Whether tiles of this source may be preloaded (see ``MapPreloader``).
    /// `false` if the server is one of ``noPreloadHosts`` or a subdomain of one.
    var allowsPreload: Bool{
        guard let host = URL(string: templateUrl)?.host()?.lowercased() else { return true }
        return !Self.noPreloadHosts.contains { host == $0 || host.hasSuffix("." + $0) }
    }

    /// The cache directory of this source: `Documents/tiles/<name>`.
    var tileDirURL: URL{
        BasePaths.tileDirURL.appendingPathComponent(name)
    }

    init(name: String, displayName: String, templateUrl: String, active: Bool = false){
        self.name = name
        self.displayName = displayName
        self.templateUrl = templateUrl
        self.active = active
    }
    
    required init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        try self.name = values.decode(String.self, forKey: .name)
        try self.displayName = values.decode(String.self, forKey: .displayName)
        try self.templateUrl = values.decode(String.self, forKey: .templateUrl)
        try self.active = values.decodeIfPresent(Bool.self, forKey: .active) ?? false
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(name, forKey: .name)
        try container.encode(displayName, forKey: .displayName)
        try container.encode(templateUrl, forKey: .templateUrl)
        try container.encode(active, forKey: .active)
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

extension Array<TileSource>{
    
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
    
}
