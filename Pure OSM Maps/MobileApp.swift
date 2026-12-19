/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

class MobileApp: NSObject, UIApplicationDelegate {
    
    override init(){
        print("App init")
        BasePaths.initializeDirs()
        MapDefaults.startZoom = 14
        TileSources.load()
        OverlayTileSources.load()
        Settings.load()
        MapStatus.load()
        TrackList.load()
    }
    
    func applicationWillTerminate(_ application: UIApplication) {
        print("app will terminate")
        let count = FileManager.default.deleteTemporaryFiles()
        if count > 0{
            print("\(count) temporary file(s) deleted")
        }
    }
    
}

@main
struct Mobile_App: App {
    
    
    @UIApplicationDelegateAdaptor var appDelegate: MobileApp
    @Environment(\.scenePhase) private var scenePhase
    
    @State var watchConnector = WatchConnector.shared
    @State var navigation = NavigationModel.shared

    var body: some Scene {
        WindowGroup {
            NavigationStack(path: $navigation.path) {
                MainView()
                    .navigationDestination(for: NavigationDestination.self) { $0.view }
            }
            .onAppear(){
                LocationService.shared.start()
                LocationService.shared.delegate = LocationStatus.shared
                WatchConnector.shared.start()
            }
        }
        .onChange(of: scenePhase) { _, phase in
            switch phase {
            case .inactive:
                print("inactive")
                break
            case .background:
                print("background")
                TileSources.shared.save()
                OverlayTileSources.shared.save()
                Settings.shared.save()
                MapStatus.shared.save()
                TrackList.shared.save()
                pauseLocationServiceIfNotRecording()
            case .active:
                print("active")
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
        if TrackStatus.shared.recording{
            if !LocationService.shared.authorizedForTracking{
                LocationService.shared.requestAlwaysAuthorization()
            }
        }
        else{
            LocationService.shared.stop()
        }
    }
    
}
