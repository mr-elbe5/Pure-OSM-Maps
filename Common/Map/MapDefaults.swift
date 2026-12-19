/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CoreLocation

/// App-wide default values and constants for the map, tracking and search.
///
/// Most values are used as initial values for ``Settings`` or ``MapStatus``.
/// Some are changed at app start, e.g. `MobileApp` sets ``startZoom``.
class MapDefaults{

    /// The OpenStreetMap copyright and attribution page.
    /// - Note: Currently not used.
    static var osmLink = "https://www.openstreetmap.org/copyright"

    /// URL template for ``ElevationProvider``. `{lat}` and `{lon}` are replaced
    /// by the coordinate.
    static var elbe5ElevationUrl = "https://gdalserver.elbe5.de/elevation?latitude={lat}&longitude={lon}"

    /// Default minimum time between two recorded trackpoints.
    static var defaultTrackpointMinInterval: TrackpointInterval = .short
    /// Default maximum horizontal uncertainty in meters for locations.
    /// - Note: Currently not used.
    static var defaultMaxHorizontalUncertainty: Double = 10.0

    /// Default distance filter for location updates.
    static var defaultDistanceFilter: LocationDistance = .gps
    /// Maximum deviation in meters for a trackpoint to count as lying on a
    /// straight line between its neighbors.
    /// - Note: Currently not used.
    static var maxTrackpointInLineDeviation: Double = 3.0

    /// Default maximum number of search results from Nominatim.
    static var defaultMaxSearchResults: Int = 5

    /// Edge length in points for preview images.
    /// - Note: Currently not used. Track images use `Track.previewSize`.
    static var previewSize: CGFloat = 100

    /// Map center used before the first location fix or saved map state.
    static var startLocation = CLLocation(latitude: 47.42, longitude: 10.98)
    /// Zoom level used when no map state has been saved.
    static var startZoom: Int = 14

    /// Initial value of `SearchStatus.searchRadius`.
    static let defaultSearchRadius : Double = 100
    
}
