/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CoreLocation

/// Client for the OpenStreetMap Nominatim geocoding service.
///
/// The query URL is built by ``SearchQuery``. The service's usage policy
/// (https://operations.osmfoundation.org/policies/nominatim/) allows at most
/// one request per second and requires an identifying User-Agent.
class Nominatim {

    /// Sends a search request and parses the JSON result.
    ///
    /// Each result needs `display_name`, `lat`, `lon` and `boundingbox`;
    /// results without them are skipped.
    ///
    /// - Warning: `completion` is not called exactly once in all cases:
    ///   - never, if `query` is not a valid URL, if the response has no data,
    ///     or if the result array is empty (i.e. nothing was found);
    ///   - twice, on a network error (once for the error, once more because
    ///     there is no HTTP 200 response).
    ///
    ///   Also, `lat` and `lon` are force-cast to `String`, which crashes if
    ///   the service ever returns another type.
    ///
    /// - Parameters:
    ///   - query: The complete request URL.
    ///   - completion: Called with the found locations (empty on errors), on a
    ///     background thread.
    static func getLocation(query: String, completion: @escaping (_ result: Array<NominatimLocation>) -> Void)  {
        //print(query)
        if let queryURL = URL(string: query){
            let session = URLSession.shared
            session.dataTask(with: queryURL, completionHandler: { data, response, err -> Void in
                var result = Array<NominatimLocation>()
                if (err != nil) {
                    completion(result)
                }
                if let httpResponse = response as? HTTPURLResponse, httpResponse.statusCode == 200 {
                    do {
                        guard let data = data else { return }
                        let jsonResult = try JSONSerialization.jsonObject(with: data, options: JSONSerialization.ReadingOptions.mutableContainers)
                        if let resultArray = jsonResult as? Array<Any>, !resultArray.isEmpty {
                            for singleResult in resultArray{
                                if let dict = singleResult as? Dictionary<String, Any>, let displayName = dict["display_name"] as? String, let boundingBox = dict["boundingbox"] as? Array<String>{
                                    if let lat = Double(dict["lat"] as! String), let lon = Double(dict["lon"] as! String){
                                        let loc = NominatimLocation(lat: lat, lon: lon, name: displayName, importance: dict["importance"] as? Double ?? 0.0, boundingBox: boundingBox)
                                        result.append(loc)
                                    }
                                }
                            }
                            completion(result)
                        }
                    } catch let err {
                        print("Nominatim error: \(err)")
                        completion(result)
                    }
                } else {
                    completion(result)
                }
            }).resume()
        }
        
    }
}

/// A single search result from ``Nominatim``.
class NominatimLocation: Identifiable, Hashable {

    /// Two results are equal only if they are the same object (same random ``id``).
    static func == (lhs: NominatimLocation, rhs: NominatimLocation) -> Bool {
        lhs.id == rhs.id
    }

    /// A random ID, created for each result.
    var id: UUID
    /// Latitude in degrees.
    var latitude: Double
    /// Longitude in degrees.
    var longitude: Double
    /// The full display name, e.g. "Berlin, Deutschland".
    var name: String
    /// Nominatim's relevance score (roughly 0…1, higher is more relevant).
    var importance: Double = 0.0
    /// The result's extent as returned by Nominatim, as strings in the order
    /// `[minLat, maxLat, minLon, maxLon]`.
    var boundingBox: Array<String>? = nil

    init(lat: Double, lon: Double, name: String, importance: Double, boundingBox: Array<String>) {
        id = UUID()
        self.latitude = lat
        self.longitude = lon
        self.name = name
        self.importance = importance
        self.boundingBox = boundingBox
    }
    
    /// The result's coordinate. (The property name has a typo: "coordidate".)
    var coordidate: CLLocationCoordinate2D{
        CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
    }
    
    /// The bounding box in world coordinates (see ``World``), or `nil` if it
    /// is missing or can't be parsed.
    ///
    /// - Important: Crashes if the bounding box has fewer than 4 entries.
    var mapRect : CGRect?{
        if let boundingBox = boundingBox, let minLat = Double(boundingBox[0]), let maxLat = Double(boundingBox[1]), let minLon = Double(boundingBox[2]), let maxLon = Double(boundingBox[3]){
            //debug("Nominatim: mapRect")
            let topLeft = CGPoint(CLLocationCoordinate2D(latitude: maxLat, longitude: minLon))
            //debug("topLeft = \(topLeft.string)")
            let bottomRight = CGPoint(CLLocationCoordinate2D(latitude: minLat, longitude: maxLon))
            //debug("bottomRight = \(bottomRight.string)")
            return CGRect(origin: topLeft, size: CGSize(width: bottomRight.x - topLeft.x, height: bottomRight.y - topLeft.y))
        }
        return nil
    }
    
    func hash(into hasher: inout Hasher) {
        hasher.combine(id)
    }
    
}
