/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// All settings related to tile sources: the available base maps and
/// overlays, the selected base map and which overlays are shown
/// (``TileSource/active``).
///
/// Saved as JSON with ``StatusManager`` under ``storeKey``. The selected base
/// map is saved by name and resolved against ``tileSources`` when decoding.
@Observable class MapSources: Codable{
    
    /// The key under which the list is saved by ``StatusManager``.
    static var storeKey = "mapSources"
    
    /// The standard OpenStreetMap tiles.
    static var osmSource: TileSource = TileSource(name: "osm", displayName: "OpenStreetMap", templateUrl: "https://tile.openstreetmap.org/{z}/{x}/{y}.png")
    /// Topographic tiles from the Elbe5 server.
    static var elbe5TopoSource: TileSource = TileSource(name: "elbe5Topo", displayName: "Elbe5 Topo", templateUrl: "https://tiles.elbe5.de/topo/{z}/{x}/{y}.png")
    /// OpenTopoMap tiles.
    static var openTopoSource: TileSource = TileSource(name: "openTopo", displayName: "Open Topomap", templateUrl: "https://a.tile.opentopomap.org/{z}/{x}/{y}.png")
    
    static var defaultSources = [MapSources.osmSource, MapSources.elbe5TopoSource, MapSources.openTopoSource]
    
    /// Hiking routes from Waymarked Trails.
    static var waymarkedTrailsSource: TileSource = TileSource(name: "waymarkedTrails", displayName: "Waymarked Trails", templateUrl: "https://tile.waymarkedtrails.org/hiking/{z}/{x}/{y}.png")

    /// Hiking trails from the Elbe5 server.
    static var hikingTrailsSource: TileSource = TileSource(name: "hikingTrails", displayName: "Hiking Trails", templateUrl: "https://tiles.elbe5.de/hiking/{z}/{x}/{y}.png")
    
    static var defaultOverlaySources = [MapSources.waymarkedTrailsSource, MapSources.hikingTrailsSource]


    /// The fallback source. It cannot be removed from ``tileSources``.
    static var defaultTileSource: TileSource = osmSource

    /// The keys under which older versions saved the base map and overlay
    /// lists separately. Read once by ``load()`` if nothing is saved under
    /// ``storeKey`` yet.
    private static let legacyTileSourcesKey = "tileSources"
    private static let legacyOverlaySourcesKey = "overlayTileSources"
    /// The key under which older versions saved the selected base map as
    /// part of the settings.
    private static let legacySettingsKey = "settings"

    /// Reads the selected base map name from settings of older versions.
    private struct LegacySettings: Codable{
        var tileSource: String?
    }

    /// The app-wide sources. Starts with the built-in sources until
    /// ``load()`` is called. The instance is never replaced, so views that
    /// keep a reference to it stay up to date.
    static let shared: MapSources = MapSources()

    /// Loads the saved sources into ``shared``, if there are any, and makes
    /// sure every source has a cache directory. Called at app start.
    static func load(){
        if let sources : MapSources = StatusManager.shared.getCodable(key: MapSources.storeKey){
            shared.update(from: sources)
        }
        else{
            // Take over the lists saved by older versions
            if let list : Array<TileSource> = StatusManager.shared.getCodable(key: legacyTileSourcesKey){
                shared.tileSources = list
            }
            if let list : Array<TileSource> = StatusManager.shared.getCodable(key: legacyOverlaySourcesKey){
                shared.overlaySources = list
            }
            if let legacy : LegacySettings = StatusManager.shared.getCodable(key: legacySettingsKey),
               let name = legacy.tileSource,
               let source = shared.tileSources.getByName(name){
                shared.tileSource = source
            }
            print("no saved data available for map sources")
        }
        shared.assertTileDirs()
    }
    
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
    
    /// Resets ``shared`` to the built-in sources and saves it.
    /// Cache directories of removed sources are not deleted.
    static func setDefaults(){
        shared.tileSources = defaultSources
        shared.overlaySources = defaultOverlaySources
        if !shared.tileSources.contains(shared.tileSource){
            shared.tileSource = defaultTileSource
        }
        shared.save()
    }
    
    enum CodingKeys: String, CodingKey {
        case tileSources
        case overlaySources
        case tileSource
    }
    
    /// The available base maps.
    var tileSources: Array<TileSource>
    /// The available overlays, in drawing order.
    var overlaySources: Array<TileSource>
    /// The selected base map.
    var tileSource: TileSource

    /// The overlays the map draws: those that are active, in drawing order.
    var activeOverlaySources: Array<TileSource>{
        overlaySources.filter { $0.active }
    }

    init(){
        tileSources = Self.defaultSources
        overlaySources = Self.defaultOverlaySources
        tileSource = Self.defaultTileSource
    }
    
    /// Decodes saved sources. An unknown selected base map falls back to
    /// ``defaultTileSource``.
    required init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        let sources = try values.decodeIfPresent(Array<TileSource>.self, forKey: .tileSources) ?? Self.defaultSources
        tileSources = sources
        try self.overlaySources = values.decodeIfPresent(Array<TileSource>.self, forKey: .overlaySources) ?? Self.defaultOverlaySources
        if let name = try values.decodeIfPresent(String.self, forKey: .tileSource),
           let source = sources.getByName(name){
            tileSource = source
        }
        else{
            tileSource = Self.defaultTileSource
        }
    }
    
    /// Encodes the sources. The selected base map is saved by name.
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(tileSources, forKey: .tileSources)
        try container.encode(overlaySources, forKey: .overlaySources)
        try container.encode(tileSource.name, forKey: .tileSource)
    }
    
    /// Takes over all values of another instance, e.g. loaded ones or ones
    /// received from the phone.
    func update(from other: MapSources){
        tileSources = other.tileSources
        overlaySources = other.overlaySources
        tileSource = other.tileSource
    }

    /// Creates missing cache directories for all sources.
    func assertTileDirs(){
        for i in 0..<tileSources.count{
            tileSources[i].assertTileDir()
        }
        for i in 0..<overlaySources.count{
            overlaySources[i].assertTileDir()
        }
    }

    /// Deletes the cache directories of all sources.
    func removeTileDirs(){
        for i in 0..<tileSources.count{
            tileSources[i].removeTileDir()
        }
        for i in 0..<overlaySources.count{
            overlaySources[i].removeTileDir()
        }
    }
    
    /// Creates a ``TileSource/name`` for a new source from its display name.
    ///
    /// The name is also the cache directory name, so only ASCII letters and
    /// digits are kept, in lowercase (`"source"` if none are left). If the
    /// name is already used by a base map or an overlay (compared without
    /// case, as the file system does), a number is appended, e.g. `"osm2"`.
    func uniqueSourceName(for displayName: String) -> String{
        let scalars = displayName.lowercased().unicodeScalars.filter {
            $0.isASCII && CharacterSet.alphanumerics.contains($0)
        }
        var base = String(String.UnicodeScalarView(scalars))
        if base.isEmpty{
            base = "source"
        }
        let usedNames = Set((tileSources.names + overlaySources.names).map { $0.lowercased() })
        var name = base
        var number = 2
        while usedNames.contains(name){
            name = "\(base)\(number)"
            number += 1
        }
        return name
    }

    /// Adds a base map and saves the list.
    func addTileSource(_ tileSource: TileSource){
        tileSources.append(tileSource)
        save()
    }

    /// Adds an overlay, saves the list and updates the map if the overlay
    /// is active.
    func addOverlaySource(_ tileSource: TileSource){
        overlaySources.append(tileSource)
        save()
        if tileSource.active{
            MapStatus.shared.updateTiles()
        }
    }

    /// Removes a base map, deletes its cached tiles and saves the list.
    ///
    /// The default source cannot be removed. If the removed source is the
    /// selected one, the selection switches to the default source and the
    /// map is updated.
    /// - Returns: Whether the source was removed.
    @discardableResult
    func removeTileSource(_ tileSource: TileSource) -> Bool{
        guard tileSource != Self.defaultTileSource,
              let idx = tileSources.firstIndex(of: tileSource) else {
            return false
        }
        tileSources.remove(at: idx)
        tileSource.removeTileDir()
        let wasSelected = self.tileSource == tileSource
        if wasSelected{
            self.tileSource = Self.defaultTileSource
        }
        save()
        if wasSelected{
            MapStatus.shared.updateTiles()
        }
        return true
    }

    /// Removes an overlay, deletes its cached tiles, saves the list and
    /// updates the map if the overlay was active.
    /// - Returns: Whether the overlay was removed.
    @discardableResult
    func removeOverlaySource(_ tileSource: TileSource) -> Bool{
        guard let idx = overlaySources.firstIndex(of: tileSource) else {
            return false
        }
        overlaySources.remove(at: idx)
        tileSource.removeTileDir()
        save()
        if tileSource.active{
            MapStatus.shared.updateTiles()
        }
        return true
    }
    
    /// Moves the source at `idx` one position up and saves the list.
    /// Does nothing for the first overlay.
    func moveOverlayUp(idx: Int){
        if idx == 0{
            return
        }
        let source = overlaySources.remove(at: idx)
        overlaySources.insert(source, at: idx-1)
        save()
    }
    
    /// Selects a base map, saves the sources and updates the map.
    func selectTileSource(_ tileSource: TileSource){
        self.tileSource = tileSource
        save()
        MapStatus.shared.updateTiles()
    }

    /// Turns a single overlay on or off, saves the sources and updates the map.
    func activateOverlay(_ tileSource: TileSource, active: Bool){
        tileSource.active = active
        save()
        MapStatus.shared.updateTiles()
    }
    
    /// Makes sure every source has a cache directory and saves the list.
    func save(){
        assertTileDirs()
        StatusManager.shared.saveCodable(key: Self.storeKey, value: self)
        print("map sources saved")
    }
    
}
