/*
 OSM Maps (Mac)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import OSLog
@Observable class Settings: Identifiable, Codable{
    
    static var storeKey = "settings"
    
    static var shared = Settings()
    
    static func load(){
        if let prefs : Settings = StatusManager.shared.getCodable(key: Settings.storeKey){
            Settings.shared = prefs
        }
        else{
            Logger.error("no saved data available for settings")
            Settings.shared = Settings()
        }
    }
    
    enum CodingKeys: String, CodingKey {
        case tileSource
        case overlayTileSource1
        case overlayTileSource2
        case showOverlay
        case followLocation
        case showDirection
        case distanceFilter
        case trackpointInterval
#if os(iOS)
        case showCenterButton
        case minHorizontalTrackpointDistance
        case maxSearchResults
#elseif os(watchOS)
        case followInBackground
        case showCurrentLocation
        case countTrackpoints
        case showHeartRate
#endif
    }
    
    var tileSource: TileSource = TileSource.defaultTileSource
    var overlayTileSource1: OverlayTileSource? = nil
    var overlayTileSource2: OverlayTileSource? = nil
    var showOverlay: Bool = false
    var hasOverlay: Bool{
        overlayTileSource1 != nil || overlayTileSource2 != nil
    }
    
    var followLocation : Bool = false
    var showDirection : Bool = true
    var trackpointInterval: TrackpointInterval = MapDefaults.defaultTrackpointMinInterval
    var distanceFilter: LocationDistance = MapDefaults.defaultDistanceFilter{
        didSet{
            LocationService.shared.updateDistanceFilter()
        }
    }
    
#if os(iOS)
    var showCenterButton: Bool = false
    var maxSearchResults = MapDefaults.defaultMaxSearchResults
#elseif os(watchOS)
    var followInBackground : Bool = true
    var showCurrentLocation : Bool = true
    var countTrackpoints : Bool = true
    var showHeartRate : Bool = true
#endif
    
    init(){
    }

    required init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        if let tileSourceString = try? values.decodeIfPresent(String.self, forKey: .tileSource){
            tileSource = TileSources.shared.first(where: { $0.name == tileSourceString }) ?? TileSource.defaultTileSource
        }
        if let tileSourceString = try? values.decodeIfPresent(String.self, forKey: .overlayTileSource1){
            overlayTileSource1 = OverlayTileSources.shared.first(where: { $0.name == tileSourceString })
        }
        if let tileSourceString = try? values.decodeIfPresent(String.self, forKey: .overlayTileSource2){
            overlayTileSource2 = OverlayTileSources.shared.first(where: { $0.name == tileSourceString })
        }
        showOverlay = try values.decodeIfPresent(Bool.self, forKey: .showOverlay) ?? false
        followLocation = try values.decodeIfPresent(Bool.self, forKey: .followLocation) ?? false
        if let dist = try values.decodeIfPresent(String.self, forKey: .distanceFilter){
            distanceFilter = LocationDistance(rawValue: dist) ?? .tight
        }
        showDirection = try values.decodeIfPresent(Bool.self, forKey: .showDirection) ?? true
        if let interval = try values.decodeIfPresent(String.self, forKey: .trackpointInterval){
            trackpointInterval = TrackpointInterval(rawValue: interval) ?? .short
        }
#if os(iOS)
        showCenterButton = try values.decodeIfPresent(Bool.self, forKey: .showCenterButton) ?? false
        maxSearchResults = try values.decodeIfPresent(Int.self, forKey: .maxSearchResults) ?? MapDefaults.defaultMaxSearchResults
#elseif os(watchOS)
        followInBackground = try values.decodeIfPresent(Bool.self, forKey: .followInBackground) ?? true
        showCurrentLocation = try values.decodeIfPresent(Bool.self, forKey: .showCurrentLocation) ?? true
        showHeartRate = try values.decodeIfPresent(Bool.self, forKey: .showHeartRate) ?? true
#endif
        overlayTileSource1 = OverlayTileSource.hikingTrailsSource
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(tileSource.name, forKey: .tileSource)
        if let overlayTileSource = overlayTileSource1{
            try container.encode(overlayTileSource.name, forKey: .overlayTileSource1)
        }
        if let overlayTileSource = overlayTileSource2{
            try container.encode(overlayTileSource.name, forKey: .overlayTileSource2)
        }
        try container.encode(showOverlay, forKey: .showOverlay)
        try container.encode(followLocation, forKey: .followLocation)
        try container.encode(showDirection, forKey: .showDirection)
        try container.encode(distanceFilter.rawValue, forKey: .distanceFilter)
#if os(iOS)
        try container.encode(showCenterButton, forKey: .showCenterButton)
        try container.encode(maxSearchResults, forKey: .maxSearchResults)
#elseif os(watchOS)
        try container.encode(followInBackground, forKey: .followInBackground)
        try container.encode(showCurrentLocation, forKey: .showCurrentLocation)
        try container.encode(showHeartRate, forKey: .showHeartRate)
#endif
    }
    
    func save(){
        StatusManager.shared.saveCodable(key: Settings.storeKey, value: self)
        Logger.debug("Settings saved")
    }
    
    func assertInitialTileDir(){
        FileManager.default.assertDirectory(url: tileSource.tileDirURL)
        let names = FileManager.default.listAllFiles(dirPath: BasePaths.tileDirURL.path())
        for name in names{
            if name.hasSuffix(".png"){
                FileManager.default.moveFile(fromURL: BasePaths.tileDirURL.appendingPathComponent(name), toURL: tileSource.tileDirURL.appendingPathComponent(name))
                Logger.info("moved file \(name)")
            }
        }
    }
    
}
