/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import OSLog

class MobileApp: NSObject, UIApplicationDelegate {
    
    override init(){
        Logger.debug("Scene will connect")
        BasePaths.initializeDirs()
        AppStatus.load()
        AppStatus.shared.updateVersion()
        MapDefaults.startZoom = 14
        TileSources.load()
        OverlayTileSources.load()
        Settings.load()
        Settings.shared.assertInitialTileDir()
        MapStatus.load()
        AppData.load()
        
        LocationService.shared.start()
        WatchConnector.shared.start()
    }
    
    func applicationWillTerminate(_ application: UIApplication) {
        Logger.debug("app will terminate")
        let count = FileManager.default.deleteTemporaryFiles()
        if count > 0{
            Logger.debug("\(count) temporary file(s) deleted")
        }
    }
    
    func applicationDidFinishLaunching() {
        Logger.error("app did finish launching")
        assertLocationService()
    }

    func applicationDidBecomeActive(){
        Logger.debug("app did become active")
        LocationService.shared.start()
    }
    
    func applicationWillResignActive(){
        Logger.debug("app will resign active")
        TileSources.shared.save()
        OverlayTileSources.shared.save()
        Settings.shared.save()
        MapStatus.shared.save()
        AppData.shared.save()
        pauseLocationServiceIfNotRecording()
    }
    
    func applicationDidEnterBackground() {
        Logger.debug("app did enter background")
        pauseLocationServiceIfNotRecording()
    }
    
    func applicationWillEnterForeground() {
        Logger.debug("app will enter foreground")
        assertLocationService()
    }
    
    private func assertLocationService(){
        if !LocationService.shared.running{
            LocationService.shared.start()
        }
    }
    
    private func pauseLocationServiceIfNotRecording(){
        if TrackRecorder.shared.isRecording{
            if !LocationService.shared.authorizedForTracking{
                LocationService.shared.requestAlwaysAuthorization()
            }
        }
        else{
            LocationService.shared.stop()
        }
    }

}

@main
struct Mobile_App: App {
    
    @UIApplicationDelegateAdaptor var appDelegate: MobileApp
    
    @State var watchConnector = WatchConnector.shared
    var body: some Scene {
        WindowGroup {
            NavigationStack() {
                ContentView()
            }
            .onAppear(){
                
            }
        }
        
    }
}
