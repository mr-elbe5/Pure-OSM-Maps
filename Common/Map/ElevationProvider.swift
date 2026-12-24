/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import CoreLocation

/// Looks up the terrain elevation for a coordinate from the Elbe5 elevation server.
///
/// The server URL is ``MapDefaults/elbe5ElevationUrl``. It returns the elevation
/// in meters as a plain text number.
class ElevationProvider{

    /// The shared instance used throughout the app.
    static var shared = ElevationProvider()
    
    /// Async variant of ``getElevation(for:result:)``. Returns `nil` on failure.
    func getElevation(for coordinate: CLLocationCoordinate2D) async -> Double? {
        await withCheckedContinuation { continuation in
            getElevation(for: coordinate){ elevation in
                continuation.resume(returning: elevation)
            }
        }
    }

    /// Requests the elevation for a coordinate asynchronously.
    ///
    /// The request has a 5 second timeout. On any failure (invalid URL, network
    /// error, non-200 status, or a response that is not a number) the result is `nil`.
    ///
    /// - Parameters:
    ///   - coordinate: The location to look up.
    ///   - result: Called once with the elevation in meters, or `nil` on failure.
    ///     It is called on a background queue, so switch to the main actor
    ///     before you update UI state.
    func getElevation(for coordinate: CLLocationCoordinate2D, result: @escaping (Double?) -> Void) {
        if let url = URL(string: MapDefaults.elbe5ElevationUrl.replacing("{lat}", with: String(coordinate.latitude)).replacing("{lon}", with: String(coordinate.longitude))){
            let request = URLRequest(url: url, cachePolicy: .reloadIgnoringCacheData, timeoutInterval: 5.0)
            let task = getElevationTask(request: request, result: result)
            DispatchQueue.global(qos: .userInitiated).async{
                //print("getting elevation")
                task.resume()
            }
        }
        else {
            result(nil)
        }
    }

    /// Creates the data task that parses the server response and calls `result`.
    private func getElevationTask(request: URLRequest, result: @escaping (Double?) -> Void) -> URLSessionDataTask{
        URLSession.shared.dataTask(with: request) { (data, response, err) in
            var statusCode = 0
            if (response != nil && response is HTTPURLResponse){
                let httpResponse = response! as! HTTPURLResponse
                statusCode = httpResponse.statusCode
            }
            if statusCode == 200, let data = data, let string = String(data: data, encoding: .utf8), let elevation = Double(string){
                //print("ElevationProvider got elevation \(elevation)")
                result(elevation)
                return
            }
            if let err = err {
                switch (err as? URLError)?.code {
                case .some(.timedOut):
                    print("ElevationProvider timeout getting elevation, error: \(err.localizedDescription)")
                default:
                    print("ElevationProvider getting elevation failed, error: \(err.localizedDescription)")
                }
            }
            else{
                print("ElevationProvider getting elevation , statusCode=\(statusCode)")
            }
            result(nil)
        }
    }

}
