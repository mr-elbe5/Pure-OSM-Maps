/*
 Pure OSM Maps (Mac)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation

/// The user settings, shared by the iOS and watchOS apps (with some
/// platform-specific options).
///
/// Saved as JSON with ``StatusManager`` under ``storeKey``.
///
/// All tile source related settings (base maps, overlays, the selected base
/// map and active overlays) are kept and saved in ``MapSources``.
@Observable class Settings: Identifiable, Codable{

    /// The key under which the settings are saved by ``StatusManager``.
    static var storeKey = "settings"

    /// The app-wide settings.
    static var shared = Settings()

    /// Replaces ``shared`` with the saved settings, or new default settings.
    /// Called at app start.
    static func load(){
        if let prefs : Settings = StatusManager.shared.getCodable(key: Settings.storeKey){
            shared = prefs
        }
        else{
            print("no saved data available for settings")
            shared = Settings()
        }
    }
    
    /// The saved keys.
    ///
    /// - Note: `countTrackpoints` is listed but not saved or loaded, so it
    ///   resets to `true` on each start. `minHorizontalTrackpointDistance` has
    ///   no matching property.
    enum CodingKeys: String, CodingKey {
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
    
    /// Whether the map follows the current location. Dragging the map turns
    /// this off.
    var followLocation : Bool = false
    /// Whether the current location marker is shown.
    var showCurrentLocation : Bool = true
    /// Whether the heading is shown; also controls heading updates in
    /// ``LocationService``.
    var showDirection : Bool = true
    /// Whether the number of trackpoints is shown while recording. Not saved.
    var countTrackpoints : Bool = true
    /// The minimum time between recorded trackpoints.
    var trackpointInterval: TrackpointInterval = MapDefaults.defaultTrackpointMinInterval
    /// The minimum distance between location updates and recorded trackpoints.
    /// Setting it applies it to ``LocationService`` right away (but not while
    /// decoding).
    var distanceFilter: LocationDistance = MapDefaults.defaultDistanceFilter{
        didSet{
            LocationService.shared.updateDistanceFilter()
        }
    }
#if os(iOS)
    /// Whether the center button is shown on the map.
    var showCenterButton: Bool = false
    /// The maximum number of search results.
    var maxSearchResults = MapDefaults.defaultMaxSearchResults
#elseif os(watchOS)
    /// Whether location updates continue when the Watch app is in the
    /// background (when not recording).
    var followInBackground: Bool = true
    /// Whether the heart rate is shown.
    var showHeartRate: Bool = true
#endif

    /// Creates settings with default values.
    init(){
    }

    /// Decodes saved settings. Missing or unknown values get defaults.
    ///
    /// - Note: `distanceFilter` is decoded twice with different fallbacks
    ///   (`.tight`, then the default). The second one wins.
    required init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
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
    
    /// Encodes the settings.
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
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
    
    /// Saves the settings with ``StatusManager``.
    func save(){
        StatusManager.shared.saveCodable(key: Settings.storeKey, value: self)
        print("Settings saved")
    }
    
}
