/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CoreLocation

/// Client for the OpenStreetMap Nominatim geocoding service.
///
/// Sends free-text searches to the public Nominatim server and returns the
/// results sorted by distance from the current map center
/// (`MapStatus.shared.getCenterCoordinate()`).
///
/// The service's usage policy
/// (https://operations.osmfoundation.org/policies/nominatim/) allows at most
/// one request per second and requires an identifying User-Agent. This class
/// does not throttle requests; callers must not search more often than that.
class Nominatim {

    /// Half the size, in degrees of latitude and longitude, of the box around
    /// the map center used for nearby searches (0.5° gives a box of about
    /// 110 km north–south; the east–west extent shrinks towards the poles).
    static let nearbyDiff = 0.5

    /// Searches Nominatim for a free-text query.
    ///
    /// Requests up to 40 results (the Nominatim maximum) in `jsonv2` format.
    /// Each result gets its ``Place/distance`` from the current map center, and
    /// the results are sorted by that distance, nearest first (Nominatim's own
    /// relevance order is not kept).
    ///
    /// - Parameters:
    ///   - query: The search text, e.g. "Berlin" or "Bahnhofstraße 1, Hamburg".
    ///     It is percent-encoded here.
    ///   - nearby: If `true`, only results inside a box of ± ``nearbyDiff``
    ///     degrees around the map center are returned (Nominatim `viewbox`
    ///     with `bounded=1`).
    /// - Returns: The found places, nearest first; empty if nothing was found.
    /// - Throws: A `URLError` if the request fails or the server does not
    ///   answer with status 200, or a `DecodingError` if the response can't be
    ///   parsed.
    static func search(_ query: String, nearby: Bool) async throws -> [Nominatim.Place] {
        var components = URLComponents(string: "https://nominatim.openstreetmap.org/search")!
        let center = MapStatus.shared.getCenterCoordinate()
        components.queryItems = [
            .init(name: "q", value: query),
            .init(name: "format", value: "jsonv2"),
            .init(name: "limit", value: "40"),   // 40 is the maximum
            .init(name: "polygon_text", value: "1"),
        ]
        if nearby{
            components.queryItems!.append(
                .init(name: "viewbox", value: "\(center.longitude - nearbyDiff),\(center.latitude + nearbyDiff),\(center.longitude + nearbyDiff),\(center.latitude - nearbyDiff)")
            )
            components.queryItems!.append(
                .init(name: "bounded", value: "1")   // only return results inside the box
            )
        }
        var request = URLRequest(url: components.url!)
        request.setValue("Pure OSM Maps/1.0", forHTTPHeaderField: "User-Agent")
        let (data, response) = try await URLSession.shared.data(for: request)
        guard (response as? HTTPURLResponse)?.statusCode == 200 else {
            throw URLError(.badServerResponse)
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let coordinate = MapStatus.shared.getCenterCoordinate()
        let origin = CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        var places:[Nominatim.Place] = try decoder.decode([Nominatim.Place].self, from: data)
        for i in 0..<places.count{
            places[i].setDistance(from: origin)
        }
        return places.sorted { $0.distance < $1.distance }
    }
    
    /// Looks up the address at a coordinate (Nominatim reverse geocoding)
    /// and its altitude (``ElevationProvider``).
    ///
    /// Both requests run in parallel.
    ///
    /// - Parameter coordinate: The position to look up.
    /// - Returns: The decoded location with its address and
    ///   ``LocationData/altitude``, or `nil` if the request fails, the server
    ///   does not answer with status 200, Nominatim reports an error (e.g.
    ///   "Unable to geocode" for a point in the sea), or the response can't be
    ///   parsed. The error is printed to the console.
    static func lookupCoordinate(_ coordinate: CLLocationCoordinate2D) async -> Nominatim.LocationData?{
        // Start the elevation request now, so it runs while Nominatim answers.
        async let elevation = ElevationProvider.shared.getElevation(for: coordinate)
        do{
            var components = URLComponents(string: "https://nominatim.openstreetmap.org/reverse")!
            components.queryItems = [
                .init(name: "lat", value: String(coordinate.latitude)),
                .init(name: "lon", value: String(coordinate.longitude)),
                .init(name: "format", value: "jsonv2")
            ]
            var request = URLRequest(url: components.url!)
            request.setValue("Pure OSM Maps/1.0", forHTTPHeaderField: "User-Agent")
            let (data, response) = try await URLSession.shared.data(for: request)
            guard (response as? HTTPURLResponse)?.statusCode == 200 else {
                throw URLError(.badServerResponse)
            }
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            // Nominatim reports failures like "Unable to geocode" with status 200
            // and a body of the form {"error": "..."}.
            if let serviceError = try? decoder.decode(ErrorResponse.self, from: data) {
                throw ServiceError(message: serviceError.error)
            }
            var locationData:Nominatim.LocationData = try decoder.decode(Nominatim.LocationData.self, from: data)
            locationData.coordinate = coordinate
            if let meters = await elevation{
                locationData.altitude = Int(meters.rounded())
            }
            return locationData
        }
        catch let(err){
            print(err)
            return nil
        }
    }

    /// The body Nominatim sends instead of a result when it can't answer.
    private struct ErrorResponse: Decodable {
        let error: String
    }

    /// An error reported by the Nominatim service itself.
    struct ServiceError: LocalizedError {
        /// The message from Nominatim, e.g. "Unable to geocode".
        let message: String

        var errorDescription: String? { message }
    }
    
    /// A single search result, decoded from Nominatim's `jsonv2` response.
    ///
    /// The JSON keys are mapped with `.convertFromSnakeCase`, e.g.
    /// `place_id` → ``placeId``, `display_name` → ``displayName``.
    struct Place: Decodable, Identifiable {

        /// The decoded keys. ``distance`` is left out because it is not part of
        /// the response. `boundingbox` is all lowercase in the JSON, so the
        /// snake case conversion doesn't turn it into `boundingBox`.
        enum CodingKeys: String, CodingKey {
            case placeId
            case displayName
            case lat
            case lon
            case boundingBox = "boundingbox"
        }

        /// Nominatim's internal ID of the place. Unique within one response,
        /// but not stable across Nominatim database updates.
        let placeId: Int
        /// The full display name, e.g. "Berlin, Deutschland".
        let displayName: String
        /// Latitude in degrees, as a string (Nominatim returns it that way).
        let lat: String
        /// Longitude in degrees, as a string (Nominatim returns it that way).
        let lon: String
        /// The place's extent as strings in the order
        /// `[minLat, maxLat, minLon, maxLon]`, or `nil` if missing.
        var boundingBox: Array<String>? = nil
        /// Distance in meters from the map center at search time. Not part of
        /// the response; set by ``Nominatim/search(_:nearby:)`` via
        /// ``setDistance(from:)``.
        var distance: CLLocationDistance = 0

        /// Same as ``placeId``.
        var id: Int { placeId }

        /// The place's position, or `nil` if ``lat`` or ``lon`` can't be parsed.
        var location: CLLocation? {
            guard let lat = Double(lat), let lon = Double(lon) else { return nil }
            return CLLocation(latitude: lat, longitude: lon)
        }

        /// Sets ``distance`` to the distance from `center`, or to 0 if the
        /// place has no valid ``location``.
        mutating func setDistance(from center: CLLocation){
            distance = location?.distance(from: center) ?? 0
        }

        /// The bounding box in world coordinates (see ``World``), or `nil` if
        /// ``boundingBox`` is missing, doesn't have 4 entries, or can't be parsed.
        var mapRect : CGRect?{
            if let boundingBox = boundingBox, boundingBox.count == 4, let minLat = Double(boundingBox[0]), let maxLat = Double(boundingBox[1]), let minLon = Double(boundingBox[2]), let maxLon = Double(boundingBox[3]){
                //debug("Nominatim: mapRect")
                let topLeft = CGPoint(CLLocationCoordinate2D(latitude: maxLat, longitude: minLon))
                //debug("topLeft = \(topLeft.string)")
                let bottomRight = CGPoint(CLLocationCoordinate2D(latitude: minLat, longitude: maxLon))
                //debug("bottomRight = \(bottomRight.string)")
                return CGRect(origin: topLeft, size: CGSize(width: bottomRight.x - topLeft.x, height: bottomRight.y - topLeft.y))
            }
            return nil
        }
        
    }
    
    struct LocationData: Decodable{
        
        /// The decoded keys. ``altitude`` is left out because it is not part
        /// of the response; it is set by ``Nominatim/lookupCoordinate(_:)``.
        enum CodingKeys: String, CodingKey {
            case address
        }

        var coordinate: CLLocationCoordinate2D = .zero
        /// Altitude in meters, rounded, or `nil` if it couldn't be found.
        var altitude: Int? = nil
        let address: Address
        
        /// The address parts. Nominatim only sends the parts that exist for
        /// a place, so all of them are optional.
        struct Address: Decodable{
            let postcode: String?
            let city: String?
            let town: String?
            let village: String?
            let hamlet: String?
            let road: String?
            /// JSON key `house_number`, mapped by `.convertFromSnakeCase`.
            let houseNumber: String?

            /// "postcode place", where place is the first of city, town,
            /// village or hamlet. Missing parts are left out; empty if none.
            func getAddressCity() -> String{
                let place = city ?? town ?? village ?? hamlet
                return [postcode, place].compactMap { $0 }.joined(separator: " ")
            }
            
            /// "road house number". Missing parts are left out; empty if none.
            func getAddressStreet() -> String{
                return [road, houseNumber].compactMap { $0 }.joined(separator: " ")
            }
        }
    }
    
}
