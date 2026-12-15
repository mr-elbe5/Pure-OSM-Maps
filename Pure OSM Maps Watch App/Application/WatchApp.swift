/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import WatchKit
import OSLog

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
    
}

@main
struct Watch_App: App {
    
    @WKApplicationDelegateAdaptor var appDelegate: WatchAppDelegate
    
    @Environment(\.scenePhase) private var scenePhase
    
    @State var phoneConnector = PhoneConnector.shared
    var body: some Scene {
        WindowGroup {
            NavigationStack() {
                WatchMainView()
            }
            .onAppear(){
                LocationService.shared.start()
                LocationService.shared.delegate = LocationStatus.shared
                WatchHealthStatus.shared.startMonitoring()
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
