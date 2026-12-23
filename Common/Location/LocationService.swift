/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CoreLocation

/// Receives location and heading updates from ``LocationService``.
///
/// Methods are called on the thread of the `CLLocationManager`, which is the
/// main thread when the manager is created there.
protocol LocationServiceDelegate {
    /// A new, valid location is available.
    func locationChanged(to location: CLLocation)
    /// A new true heading in degrees is available.
    func directionChanged(to direction: CLLocationDirection)
}

/// Wraps `CLLocationManager`: starts and stops location and heading updates,
/// handles authorization, and passes updates on.
///
/// Each update is written to ``LocationStatus`` and then passed to the
/// ``delegate`` (in the app, also `LocationStatus`).
///
/// ## Authorization
/// ``start()`` asks for *When In Use* access. *Always* access, needed to keep
/// recording in the background, is requested with
/// ``requestAlwaysAuthorization()`` when the app goes to the background while
/// recording (see `MobileApp`).
///
/// ## Configuration
/// - Accuracy: nearest ten meters.
/// - Distance filter: `Settings.shared.distanceFilter`, set at creation and by
///   ``updateDistanceFilter()``.
/// - Heading filter: 5°. Heading updates run only if
///   `Settings.shared.showDirection` is on.
/// - Background updates are allowed.
class LocationService: NSObject{

    /// The initial heading (north).
    /// - Note: Currently not used.
    static var startDirection : CLLocationDirection = 0

    /// The app-wide location service.
    static var shared: LocationService = LocationService()

    /// Gets every valid location and heading update.
    var delegate: LocationServiceDelegate?

    /// Whether location updates have been started.
    var running = false

    /// Whether the app has *Always* access, needed for background recording.
    var authorizedForTracking : Bool{
        clManager.authorizationStatus == .authorizedAlways
    }

    private let clManager = CLLocationManager()

    /// Creates and configures the location manager. Updates don't start until
    /// ``start()`` is called.
    ///
    /// - Note: For the `.gps` distance filter, the distance used is the
    ///   accuracy of the current location at that moment. Before the first
    ///   fix that is `0`, so no distance filter is applied.
    override init() {
        super.init()
        clManager.activityType = .other
        clManager.desiredAccuracy = kCLLocationAccuracyNearestTenMeters
        clManager.distanceFilter = Settings.shared.distanceFilter.distance
        clManager.headingFilter = 5.0
        clManager.delegate = self
        clManager.allowsBackgroundLocationUpdates = true
    }
    
    deinit{
        stop()
    }
    
    /// Requests *When In Use* access (if not yet decided) and starts location
    /// updates, plus heading updates if enabled in the settings.
    func start(){
        print("starting location manager")
        clManager.requestWhenInUseAuthorization()
        clManager.startUpdatingLocation()
        if Settings.shared.showDirection{
            clManager.startUpdatingHeading()
        }
        running = true
    }
    
    /// Stops location updates, and heading updates if enabled in the settings.
    func stop(){
        print("stopping location manager")
        clManager.stopUpdatingLocation()
        if Settings.shared.showDirection{
            clManager.stopUpdatingHeading()
        }
        running = false
    }
    
    /// Applies the current distance filter setting to the location manager.
    func updateDistanceFilter(){
        clManager.distanceFilter = Settings.shared.distanceFilter.distance
    }
    
    /// Starts or stops heading updates to match `Settings.shared.showDirection`.
    func updateShowDirection(){
        if Settings.shared.showDirection{
            clManager.startUpdatingHeading()
        }else{
            clManager.stopUpdatingHeading()
        }
    }
    
    /// Asks for *Always* access, so that locations can be recorded in the background.
    func requestAlwaysAuthorization(){
        clManager.requestAlwaysAuthorization()
    }
    
}

extension LocationService: CLLocationManagerDelegate{

    /// Reacts to authorization changes: asks again if undecided, and starts
    /// location updates once *When In Use* access is granted. Denied and
    /// restricted access are only logged.
    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        switch manager.authorizationStatus {
        case .denied :
            print("Location access denied")
        case .restricted:
            print("Location access restricted")
        case .notDetermined:
            print("Location access not Determined")
            manager.requestWhenInUseAuthorization()
        case .authorizedWhenInUse :
            print("Location access authorized when in use")
            manager.allowsBackgroundLocationUpdates = true
            manager.startUpdatingLocation()
        default:
            break
        }
    }
     
    /// Passes on the newest location, unless its horizontal accuracy is `-1`
    /// (invalid). Older locations in the batch are dropped.
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        if let loc = locations.last, loc.horizontalAccuracy != -1{
            LocationStatus.shared.location = loc
            delegate?.locationChanged(to: loc)
            //print("acc = \(loc.horizontalAccuracy)")
        }
    }
  
    /// Passes on the true heading if direction display is enabled.
    ///
    /// `trueHeading` is negative when it is not available, e.g. without a
    /// location fix.
    func locationManager(_ manager: CLLocationManager, didUpdateHeading newHeading: CLHeading) {
        if Settings.shared.showDirection{
            let direction = newHeading.trueHeading
            LocationStatus.shared.direction = direction
            delegate?.directionChanged(to: direction)
        }
    }
    
    /// Logs location errors. Updates are not stopped.
    func locationManager(_ manager: CLLocationManager, didFailWithError error: any Error) {
        print("Error: \(error)")    
    }
    
}
