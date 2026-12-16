/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import WatchKit

class WatchAppDelegate: NSObject, WKApplicationDelegate {
    
    override init(){
        BasePaths.initializeDirs()
        World.scrollWidthFactor = 1.0
        MapDefaults.startZoom = 14
        TileSources.load()
        OverlayTileSources.load()
        Settings.load()
        Settings.shared.assertInitialTileDir()
        Settings.shared.followLocation = true
        MapStatus.shared.setZoom(MapDefaults.startZoom)
        TrackRecorder.shared.delegate = TrackStatus.shared
        //TileProvider.shared?.dumpTiles()
    }
    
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
        if !Settings.shared.followInBackground && !TrackRecorder.shared.isTracking {
            print("stopping location service")
            LocationService.shared.stop()
        }
    }
    
    func applicationDidEnterBackground() {
        print("app did enter background")
        if !Settings.shared.followInBackground && !TrackRecorder.shared.isTracking {
            print("stopping location service")
            LocationService.shared.stop()
        }
    }
    
    func applicationWillEnterForeground() {
        print("app will enter foreground")
        LocationService.shared.start()
    }

}

@main
struct Watch_App: App {
    
    @WKApplicationDelegateAdaptor var appDelegate: WatchAppDelegate
    
    @State var phoneConnector = PhoneConnector.shared
    var body: some Scene {
        WindowGroup {
            NavigationStack() {
                WatchMainView()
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
