/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation

/// A tile source drawn over the base map, e.g. hiking trails.
///
/// Overlay tiles are usually transparent PNGs. Each overlay can be turned on or
/// off, and ``idx`` stores its position in ``OverlayTileSources/shared``.
class OverlayTileSource: TileSource{

    /// Hiking routes from Waymarked Trails.
    static var waymarkedTrailsSource: OverlayTileSource = OverlayTileSource(name: "waymarkedTrails", displayName: "Waymarked Trails", templateUrl: "https://tile.waymarkedtrails.org/hiking/{z}/{x}/{y}.png")

    /// Hiking trails from the Elbe5 server.
    static var hikingTrailsSource: OverlayTileSource = OverlayTileSource(name: "hikingTrails", displayName: "Hiking Trails", templateUrl: "https://tiles.elbe5.de/hiking/{z}/{x}/{y}.png")

    /// The keys of this subclass. They are encoded in the same container as
    /// the ``TileSource`` keys.
    enum CodingKeys: String, CodingKey {
        case idx
        case active
    }

    /// Position in ``OverlayTileSources/shared``. Kept in sync by
    /// ``OverlayTileSources/updateIndices()``.
    var idx: Int = 0
    /// Whether the overlay is turned on.
    var active: Bool = false

    override init(name: String, displayName: String, templateUrl: String){
        super.init(name: name, displayName: displayName, templateUrl: templateUrl)
    }
    
    required init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        try idx = values.decode(Int.self, forKey: .idx)
        try active = values.decode(Bool.self, forKey: .active)
        try super.init(from: decoder)
    }
    
    override func encode(to encoder: Encoder) throws {
        try super.encode(to: encoder)
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(idx, forKey: .idx)
        try container.encode(active, forKey: .active)
    }
    
}

/// Overlays are sorted by ``OverlayTileSource/idx``.
extension OverlayTileSource: Comparable{

    public static func < (lhs: OverlayTileSource, rhs: OverlayTileSource) -> Bool {
        lhs.idx < rhs.idx
    }
    
}

/// The list of available overlay sources.
typealias OverlayTileSources = Array<OverlayTileSource>

extension OverlayTileSources{

    /// The key under which the list is saved by ``StatusManager``.
    static var storeKey = "overlayTileSources"

    /// The app-wide list of overlays. Starts with the built-in overlays until
    /// ``load()`` is called.
    static var shared: OverlayTileSources = [.waymarkedTrailsSource, .hikingTrailsSource]

    /// Loads the saved list into ``shared``, if there is one, and makes sure
    /// every overlay has a cache directory. Called at app start.
    static func load(){
        if let list : OverlayTileSources = StatusManager.shared.getCodable(key: OverlayTileSources.storeKey){
            shared = list
            shared.updateIndices()
        }
        else{
            print("no saved data available for overlay tile sources")
        }
        shared.assertTileDirs()
    }
    
    /// Replaces ``shared`` with the built-in overlays and saves it.
    static func setDefaults(){
        shared = [.waymarkedTrailsSource, .hikingTrailsSource]
        shared.updateIndices()
        shared.save()
    }

    /// Creates missing cache directories for all overlays.
    func assertTileDirs(){
        for i in 0..<count{
            self[i].assertTileDir()
        }
    }

    /// Makes sure every overlay has a cache directory and saves the list.
    func save(){
        assertTileDirs()
        StatusManager.shared.saveCodable(key: Self.storeKey, value: self)
        print("overlay tile sources saved")
    }
    
    /// The names of all overlays, in list order.
    var names: Array<String>{
        var list = Array<String>()
        for i in 0..<count{
            list.append(self[i].name)
        }
        return list
    }

    /// The display names of all overlays, in list order.
    var displayNames: Array<String>{
        var list = Array<String>()
        for i in 0..<count{
            list.append(self[i].displayName)
        }
        return list
    }

    /// Returns the overlay with the given name, or `nil`.
    func getByName(_ name: String) -> OverlayTileSource?{
        for i in 0..<count{
            if self[i].name == name{
                return self[i]
            }
        }
        return nil
    }
    
    /// Returns the overlay with the given URL template, or `nil`.
    func getByUrl(_ url: String) -> OverlayTileSource?{
        for i in 0..<count{
            if self[i].templateUrl == url{
                return self[i]
            }
        }
        return nil
    }
    
    /// Turns an overlay on or off and saves the list.
    func activate(_ source: OverlayTileSource, active: Bool){
        source.active = active
        save()
    }
    
    /// Removes an overlay, deletes its cached tiles, and saves the list.
    ///
    /// - Note: The indices of the remaining overlays are not updated.
    mutating func remove(_ tileSource: OverlayTileSource){
        for i in 0..<count{
            if self[i] == tileSource{
                self.remove(at: i)
                tileSource.removeTileDir()
                break
            }
        }
        save()
    }
    
    /// Moves the overlay at `idx` one position up and saves the list.
    /// Does nothing for the first overlay.
    mutating func moveUp(idx: Int){
        if idx == 0{
            return
        }
        let source = self.remove(at: idx)
        self.insert(source, at: idx-1)
        updateIndices()
        save()
    }
    
    /// Sets each overlay's ``OverlayTileSource/idx`` to its position in the list.
    func updateIndices(){
        for i in 0..<count{
            self[i].idx = i
        }
    }
    
}
