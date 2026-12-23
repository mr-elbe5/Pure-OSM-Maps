/*
 Pure OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import WatchKit

/// The Watch app's lifecycle handling.
///
/// At creation it sets up the directories and loads the tile sources and
/// settings (in that order, see `Settings`). On the Watch the map always
/// follows the current location at start, and horizontal scrolling is limited
/// to one world width.
///
/// Location updates run while the app is active. When it goes inactive or to
/// the background, they stop unless `Settings.shared.followInBackground` is on
/// or a track is being recorded.
class WatchAppDelegate: NSObject, WKApplicationDelegate {

    override init(){
        BasePaths.initializeDirs()
        World.scrollWidthFactor = 1.0
        MapDefaults.startZoom = 14
        TileSources.load()
        OverlayTileSources.load()
        Settings.load()
        Settings.shared.followLocation = true
        MapStatus.shared.setZoom(MapDefaults.startZoom)
    }
    
    /// Starts location updates and heart rate monitoring.
    func applicationDidFinishLaunching() {
        print("app did finish launching")
        LocationService.shared.start()
        LocationService.shared.delegate = LocationStatus.shared
        WatchHealthStatus.shared.startMonitoring()
    }

    func applicationDidBecomeActive(){
        print("app did become active")
        LocationService.shared.start()
    }
    
    func applicationWillResignActive(){
        print("app will resign active")
        if !Settings.shared.followInBackground && !TrackRecorder.shared.recording{
            print("stopping location service")
            LocationService.shared.stop()
        }
    }
    
    func applicationDidEnterBackground() {
        print("app did enter background")
        if !Settings.shared.followInBackground && !TrackRecorder.shared.recording{
            print("stopping location service")
            LocationService.shared.stop()
        }
    }
    
    func applicationWillEnterForeground() {
        print("app will enter foreground")
        LocationService.shared.start()
    }

}

/// The Watch app: a navigation stack with the map (`WatchMainView`) as root.
///
/// When the UI appears, the map is sized to the screen and centered on the
/// last known location.
@main
struct Watch_App: App {

    @WKApplicationDelegateAdaptor var appDelegate: WatchAppDelegate
    @State var navigation = NavigationModel.shared
    @State var phoneConnector = PhoneConnector.shared
    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $navigation.path) {
                WatchMainView()
                    .navigationDestination(for: NavigationDestination.self) { $0.view }
            }
            .onAppear(){
                MapStatus.shared.updateViewSize(WKInterfaceDevice.current().screenBounds.size)
                MapStatus.shared.setCenterCoordinate(LocationStatus.shared.coordinate)
                LocationService.shared.delegate = LocationStatus.shared
                MapStatus.shared.updateTiles()
            }
        }
        
    }
}
