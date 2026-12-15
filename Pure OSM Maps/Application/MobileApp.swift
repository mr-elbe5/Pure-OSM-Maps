/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import OSLog

class MobileApp: NSObject, UIApplicationDelegate {
    
    override init(){
        Logger.debug("App init")
        BasePaths.initializeDirs()
        MapDefaults.startZoom = 14
        TileSources.load()
        OverlayTileSources.load()
        Settings.load()
        Settings.shared.assertInitialTileDir()
        //MapStatus.load()
        AppData.load()
    }
    
    func applicationWillTerminate(_ application: UIApplication) {
        Logger.debug("app will terminate")
        let count = FileManager.default.deleteTemporaryFiles()
        if count > 0{
            Logger.debug("\(count) temporary file(s) deleted")
        }
    }
    
}

@main
struct Mobile_App: App {
    
    @UIApplicationDelegateAdaptor var appDelegate: MobileApp
    
    @Environment(\.scenePhase) private var scenePhase
    
    @State var watchConnector = WatchConnector.shared
    var body: some Scene {
        WindowGroup {
            NavigationStack() {
                MainView()
            }
            .onAppear(){
                LocationService.shared.start()
                LocationService.shared.delegate = LocationStatus.shared
                UIDevice.current.beginGeneratingDeviceOrientationNotifications()
                OrientationStatus.shared.orientation = UIDevice.current.orientation
                WatchConnector.shared.start()
            }
            .onReceive(NotificationCenter.default.publisher(
                for: UIDevice.orientationDidChangeNotification
            )) { _ in
                OrientationStatus.shared.orientation = UIDevice.current.orientation
                OrientationStatus.shared.orientationChanged()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .inactive:
                Logger.debug("inactive")
                break
            case .background:
                Logger.debug("background")
                TileSources.shared.save()
                OverlayTileSources.shared.save()
                Settings.shared.save()
                MapStatus.shared.save()
                AppData.shared.save()
                pauseLocationServiceIfNotRecording()
            case .active:
                Logger.debug("active")
                assertLocationService()
            @unknown default:
                break
            }
        }
        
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
