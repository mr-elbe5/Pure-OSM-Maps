/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CoreLocation

/// Builds a Nominatim search request from the current ``SearchStatus`` and
/// runs it.
///
/// The search text, target and region type come from `SearchStatus.shared`.
/// For the region types `.current` and `.radius`, set ``coordinateRegion``
/// before searching; the results are then limited to that area.
class SearchQuery {

    /// Where to search. The raw value is saved in ``SearchStatus``.
    enum SearchRegion: Int{
        /// Everywhere.
        case unlimited
        /// Within the visible map area.
        case current
        /// Within a radius around a point.
        case radius

        /// Localized names, in case order (for pickers).
        static var names: [String] {
            ["unlimitedRegion".localize(), "currentRegion".localize(), "radiusRegion".localize()]
        }
    }
    
    /// What to search for. The raw value is saved in ``SearchStatus``.
    enum SearchTarget: Int{
        /// Free-text search (Nominatim `q`).
        case any
        /// Cities (Nominatim `city`).
        case city
        /// Streets (Nominatim `street`).
        case street
        /// Points of interest by amenity type, e.g. "restaurant"
        /// (Nominatim `amenity`).
        case poi

        /// Localized names, in case order (for pickers).
        static var names: [String] {
            ["anyTarget".localize(), "cityTarget".localize(), "streetTarget".localize(), "poiTarget".localize()]
        }
    }
    
    /// The area to limit the search to, for the region types `.current` and
    /// `.radius`. Ignored for `.unlimited`, and if `nil`.
    var coordinateRegion: CoordinateRegion? = nil
    /// The search radius, copied from ``SearchStatus`` when the query is created.
    ///
    /// It is not used to build the request; for `.radius` the caller must
    /// set ``coordinateRegion`` to an area of that size.
    var searchRadius: Double = SearchStatus.shared.searchRadius

    /// The complete Nominatim request URL, or `nil` if the search text can't
    /// be percent-encoded.
    ///
    /// The number of results is limited by `Settings.shared.maxSearchResults`.
    /// With a region, the Nominatim `viewbox` is set with `bounded=1`, so only
    /// results inside the region are returned.
    ///
    /// - Note: The text is encoded with `.urlHostAllowed`, which leaves `&`,
    ///   `=` and `+` unencoded. Search texts containing them produce a wrong
    ///   query.
    var searchQuery: String?{
        if let searchString = SearchStatus.shared.searchString.addingPercentEncoding(withAllowedCharacters: .urlHostAllowed){
            var query : String
            switch SearchStatus.shared.searchTarget{
            case .city:
                query = "https://nominatim.openstreetmap.org/search?city=\(searchString)&format=json&limit=\(Settings.shared.maxSearchResults)&polygon_text=1"
            case .street:
                query =  "https://nominatim.openstreetmap.org/search?street=\(searchString)&format=json&limit=\(Settings.shared.maxSearchResults)&polygon_text=1"
            case .poi: query =  "https://nominatim.openstreetmap.org/search?amenity=\(searchString)&format=json&limit=\(Settings.shared.maxSearchResults)&polygon_text=1"
            default: query =  "https://nominatim.openstreetmap.org/search?q=\(searchString)&format=json&limit=\(Settings.shared.maxSearchResults)&polygon_text=1"
            }
            if SearchStatus.shared.searchRegion == .current || SearchStatus.shared.searchRegion == .radius, let region = coordinateRegion{
                query += "&viewbox=\(region.minLongitude),\(region.minLatitude),\(region.maxLongitude),\(region.maxLatitude)&bounded=1"
            }
            return query
        }
        return nil
    }
    
    init(){
    }
    
    /// Runs the search with ``Nominatim/getLocation(query:completion:)``.
    ///
    /// - Parameter completion: Called with the results, or with `nil` if no
    ///   query could be built. See ``Nominatim`` for the cases in which it is
    ///   not called exactly once.
    func search(completion: @escaping (_ result: Array<NominatimLocation>?) -> Void)  {
        if let query = searchQuery{
            Nominatim.getLocation(query: query, completion: completion)
        }
        else{
            completion(nil)
        }
    }

}
