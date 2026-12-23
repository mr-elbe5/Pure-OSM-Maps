/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CoreLocation

/// Reverse geocoding and address formatting.
extension CLPlacemark{

    /// Looks up the placemark (address) for a coordinate.
    static func getPlacemark(for coordinate: CLLocationCoordinate2D, result: @escaping(CLPlacemark?) -> Void){
        getPlacemark(for: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude), result: result)
    }
    
    /// Looks up the placemark (address) for a location.
    ///
    /// The `CLGeocoder` call is commented out (marked todo), so this currently
    /// always returns `nil` right away.
    static func getPlacemark(for location: CLLocation, result: @escaping(CLPlacemark?) -> Void){
        //todo
        /*CLGeocoder().reverseGeocodeLocation(location, completionHandler: { (placemarks, error) in
            if let error = error{
                print(error: error)
                result(nil)
                return
            }
            if let placemark =  placemarks?[0]{
                //print("got placemark")
                result(placemark)
            }
            else{
                //print("no placemark")
                result(nil)
            }
        })*/
        result(nil)
    }
    
    /// Looks up placemarks for several locations; the result has one entry
    /// per location. Never calls `result` for an empty list.
    static func getPlacemarks(for locations: [CLLocation], result: @escaping([CLPlacemark?]) -> Void){
        var placemarks = [CLPlacemark?]()
        for _ in locations{
            placemarks.append(nil)
        }
        var done = 0
        for i in 0..<locations.count{
            let location = locations[i]
            getPlacemark(for: location, result: { (placemark) in
                placemarks[i] = placemark
                done += 1
                if done == locations.count{
                    result(placemarks)
                }
            })
        }
    }
    
    var nameString: String?{
        if let name = name{
            if name.isEmpty || name == postalCode{
                return nil
            }
            else{
                return name
            }
        }
        return nil
    }
    
    /// Street and house number, or `nil` if unknown.
    var street: String?{
        let address = "\(thoroughfare ?? "") \(subThoroughfare ?? "")".trim()
        return address.isEmpty ? nil : address
    }
    
    /// Postal code and city.
    /// - Note: Never `nil` or empty: without data it is a single space.
    var city: String?{
        let address = "\(postalCode ?? "") \(locality ?? "")"
        return address.isEmpty ? nil : address
    }
    
    var asString: String{
        if let name = name, !name.isEmpty{
            return name
        }
        if let street = street{
            if let city = city{
                return "\(street)\n\(city)"
            }
            return street
        }
        if let city = city{
            return city
        }
        return ""
    }
    
}
