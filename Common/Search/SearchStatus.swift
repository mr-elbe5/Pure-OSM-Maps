/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CoreLocation

/// The user's search settings: text, target, region type and radius.
///
/// Read by ``SearchQuery`` to build the request. Saved and loaded with
/// ``StatusManager`` through ``save()`` and ``load()``.
class SearchStatus: Identifiable, Codable{

    /// The key under which the status is saved by ``StatusManager``.
    static var storeKey = "searchStatus"

    /// The app-wide search status.
    static var shared = SearchStatus()

    /// Replaces ``shared`` with the saved status, or a new default status.
    static func load(){
        if let status : SearchStatus = StatusManager.shared.getCodable(key: SearchStatus.storeKey){
            SearchStatus.shared = status
        }
        else{
            print("no saved data available for search status")
            SearchStatus.shared = SearchStatus()
        }
    }
    
    enum CodingKeys: String, CodingKey {
        case searchString
        case searchTarget
        case searchRegion
        case searchRadius
    }
    
    /// The text to search for.
    var searchString : String = ""
    /// What to search for.
    var searchTarget : SearchQuery.SearchTarget = .any
    /// Where to search.
    var searchRegion : SearchQuery.SearchRegion = .unlimited
    /// The radius for the `.radius` region type.
    var searchRadius : Double = MapDefaults.defaultSearchRadius

    init(){
    }

    /// Decodes a saved status. Missing or unknown values get the defaults.
    required init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        searchString = try values.decodeIfPresent(String.self, forKey: .searchString) ?? ""
        var s = try values.decodeIfPresent(Int.self, forKey: .searchTarget) ?? 0
        searchTarget = SearchQuery.SearchTarget(rawValue: s) ?? .any
        s = try values.decodeIfPresent(Int.self, forKey: .searchRegion) ?? 0
        searchRegion = SearchQuery.SearchRegion(rawValue: s) ?? .unlimited
        searchRadius = try values.decodeIfPresent(Double.self, forKey: .searchRadius) ?? MapDefaults.defaultSearchRadius
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(searchString, forKey: .searchString)
        try container.encode(searchTarget.rawValue, forKey: .searchTarget)
        try container.encode(searchRegion.rawValue, forKey: .searchRegion)
        try container.encode(searchRadius, forKey: .searchRadius)
    }
    
    /// Saves the status with ``StatusManager``.
    func save(){
        StatusManager.shared.saveCodable(key: SearchStatus.storeKey, value: self)
    }
    
}

