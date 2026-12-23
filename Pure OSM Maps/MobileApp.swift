/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The iOS app delegate.
///
/// At creation it sets up the directories and loads all saved state. The
/// order matters: tile sources must be loaded before `Settings` (see there).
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
        SearchStatus.load()
    }
    
    /// Deletes temporary files, e.g. exported GPX files.
    ///
    /// Not called reliably: the system usually ends suspended apps without it.
    func applicationWillTerminate(_ application: UIApplication) {
        print("app will terminate")
        let count = FileManager.default.deleteTemporaryFiles()
        if count > 0{
            print("\(count) temporary file(s) deleted")
        }
    }
    
}

/// The iOS app: a navigation stack with the map (`MainView`) as root.
///
/// ## Lifecycle
/// - **UI appears:** starts location updates and the Watch connection.
/// - **Background:** saves all state (tile sources, settings, map status,
///   tracks, search status). Location updates stop, unless a track is being recorded; then
///   *Always* location access is requested if not granted yet.
/// - **Active:** restarts location updates if they were stopped.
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
                SearchStatus.shared.save()
                pauseLocationServiceIfNotRecording()
            case .active:
                print("active")
                assertLocationService()
            @unknown default:
                break
            }
        }
        
    }
    
    /// Starts location updates if they are not running.
    private func assertLocationService(){
        if !LocationService.shared.running{
            LocationService.shared.start()
        }
    }
    
    /// Stops location updates when going to the background, unless a track is
    /// being recorded.
    private func pauseLocationServiceIfNotRecording(){
        if TrackRecorder.shared.recording{
            if !LocationService.shared.authorizedForTracking{
                LocationService.shared.requestAlwaysAuthorization()
            }
        }
        else{
            LocationService.shared.stop()
        }
    }
    
}
