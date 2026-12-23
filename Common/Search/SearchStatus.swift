/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CoreLocation

/// The user's last search: the search text, whether to search only near the
/// map center, and the results.
///
/// The settings match the parameters of ``Nominatim/search(_:nearby:)``.
/// They are saved and loaded with ``StatusManager`` through ``save()`` and
/// ``load()``; the results are not.
@Observable class SearchStatus: Identifiable, Codable{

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
        case nearby
    }
    
    /// The text to search for.
    var searchString : String = ""
    /// If `true`, search only in the area around the map center
    /// (see ``Nominatim/nearbyDiff``); otherwise search everywhere.
    var nearby : Bool = false

    /// The places found by the last search. Not saved.
    var searchResults:[Nominatim.Place] = []

    init(){
    }

    /// Decodes a saved status. Missing values get the defaults (empty text,
    /// `nearby` off). Keys from older versions (`searchTarget`,
    /// `searchRegion`, `searchRadius`) are ignored.
    required init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        searchString = try values.decodeIfPresent(String.self, forKey: .searchString) ?? ""
        nearby = try values.decodeIfPresent(Bool.self, forKey: .nearby) ?? false
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(searchString, forKey: .searchString)
        try container.encode(nearby, forKey: .nearby)
    }
    
    /// Saves the status with ``StatusManager``.
    func save(){
        StatusManager.shared.saveCodable(key: SearchStatus.storeKey, value: self)
    }
    
}

