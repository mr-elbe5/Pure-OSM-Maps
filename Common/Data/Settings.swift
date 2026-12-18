/*
 OSM Maps (Mac)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
@Observable class Settings: Identifiable, Codable{
    
    static var storeKey = "settings"
    
    static var shared = Settings()
    
    static func load(){
        if let prefs : Settings = StatusManager.shared.getCodable(key: Settings.storeKey){
            shared = prefs
        }
        else{
            print("no saved data available for settings")
            shared = Settings()
        }
    }
    
    enum CodingKeys: String, CodingKey {
        case tileSource
        case overlayTileSources
        case showOverlay
        case followLocation
        case showDirection
        case showCurrentLocation
        case countTrackpoints
        case distanceFilter
        case trackpointInterval
        case minHorizontalTrackpointDistance
#if os(iOS)
        case showCenterButton
        case maxSearchResults
#elseif os(watchOS)
        case followInBackground
        case showHeartRate
#endif
    }
    
    var tileSource: TileSource = TileSource.defaultTileSource
    var overlayTileSources: [OverlayTileSource] = []
    var showOverlay: Bool = false
    var hasOverlay: Bool{
        !overlayTileSources.isEmpty
    }
    
    var followLocation : Bool = false
    var showCurrentLocation : Bool = true
    var showDirection : Bool = true
    var countTrackpoints : Bool = true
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
    var followInBackground: Bool = true
    var showHeartRate: Bool = true
#endif
    
    init(){
    }

    required init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        if let tileSourceString = try? values.decodeIfPresent(String.self, forKey: .tileSource){
            tileSource = TileSources.shared.first(where: { $0.name == tileSourceString }) ?? TileSource.defaultTileSource
        }
        let overlayNames: [String] = try values.decodeIfPresent([String].self, forKey: .overlayTileSources) ?? []
        for overlayName in overlayNames {
            if let overlaySource = OverlayTileSources.shared.first(where: {$0.name == overlayName}){
                overlayTileSources.append(overlaySource)
            }
        }
        showOverlay = try values.decodeIfPresent(Bool.self, forKey: .showOverlay) ?? true
        followLocation = try values.decodeIfPresent(Bool.self, forKey: .followLocation) ?? false
        if let dist = try values.decodeIfPresent(String.self, forKey: .distanceFilter){
            distanceFilter = LocationDistance(rawValue: dist) ?? .tight
        }
        showDirection = try values.decodeIfPresent(Bool.self, forKey: .showDirection) ?? true
        showCurrentLocation = try values.decodeIfPresent(Bool.self, forKey: .showCurrentLocation) ?? true
        if let interval = try values.decodeIfPresent(String.self, forKey: .trackpointInterval){
            trackpointInterval = TrackpointInterval(rawValue: interval) ?? .short
        }
        if let filterName = try values.decodeIfPresent(String.self, forKey: .distanceFilter){
            distanceFilter = LocationDistance(rawValue: filterName) ?? MapDefaults.defaultDistanceFilter
        }
#if os(iOS)
        showCenterButton = try values.decodeIfPresent(Bool.self, forKey: .showCenterButton) ?? false
        maxSearchResults = try values.decodeIfPresent(Int.self, forKey: .maxSearchResults) ?? MapDefaults.defaultMaxSearchResults
#elseif os(watchOS)
        followInBackground = try values.decodeIfPresent(Bool.self, forKey: .followInBackground) ?? true
        showHeartRate = try values.decodeIfPresent(Bool.self, forKey: .showHeartRate) ?? true
#endif
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(tileSource.name, forKey: .tileSource)
        var overlayNames: [String] = []
        for overlaySource in overlayTileSources {
            overlayNames.append(overlaySource.name)
        }
        try container.encode(overlayNames, forKey: .overlayTileSources)
        try container.encode(showOverlay, forKey: .showOverlay)
        try container.encode(followLocation, forKey: .followLocation)
        try container.encode(showDirection, forKey: .showDirection)
        try container.encode(showCurrentLocation, forKey: .showCurrentLocation)
        try container.encode(trackpointInterval.rawValue, forKey: .trackpointInterval)
        try container.encode(distanceFilter.rawValue, forKey: .distanceFilter)
#if os(iOS)
        try container.encode(showCenterButton, forKey: .showCenterButton)
        try container.encode(maxSearchResults, forKey: .maxSearchResults)
#elseif os(watchOS)
        try container.encode(followInBackground, forKey: .followInBackground)
        try container.encode(showHeartRate, forKey: .showHeartRate)
#endif
    }
    
    func save(){
        StatusManager.shared.saveCodable(key: Settings.storeKey, value: self)
        print("Settings saved")
    }
    
}
