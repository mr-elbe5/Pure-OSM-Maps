/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The Watch main screen: the map with location marker, accuracy, heart rate
/// and altitude, plus buttons along the edges for settings, map settings,
/// re-centering, track recording and zoom.
///
/// - Note: Like `MainView`, it passes the view size to ``MapStatus`` inside
///   the `GeometryReader` body. The re-center button only sets the center
///   coordinate without updating the tiles, so the map moves with the next
///   location update.
struct WatchMainView: View {
    
    @State var trackStatus = TrackStatus.shared
    @State var visibleTrack = VisibleTrack.shared
    @State var healthStatus = WatchHealthStatus.shared
    @State var settings = Settings.shared
    @State var mapStatus = MapStatus.shared
    
    var body: some View {
        GeometryReader{ proxy in
            MapStatus.shared.updateViewSize(proxy.size)
            return ZStack(){
                MapView()
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .background(.secondary)
                    .clipped()
                    .focusable()
                MapTopLayer()
                if settings.showCurrentLocation{
                    LocationView()
                        .offset(mapStatus.currentLocationOffset)
                }
                AccuracyView()
                    .position(x: 30, y: 15)
                if settings.showHeartRate, healthStatus.isMonitoring{
                    Text("❤️")
                        .font(.system(size: 12))
                        .offset(y: -proxy.size.height/2 + 20)
                    Text("\(Int(healthStatus.heartRate))")
                        .font(.system(size: 16))
                        .foregroundColor(.black)
                        .offset(x: 20, y: -proxy.size.height/2 + 20)
                }
                if settings.showCurrentLocation {
                    Image(systemName: "triangle.bottomhalf.filled")
                        .foregroundColor(.black)
                        .offset(y: proxy.size.height/2 - 20)
                    Text("\(Int(LocationStatus.shared.location.altitude)) m")
                        .font(.system(size: 16))
                        .foregroundColor(.black)
                        .offset(x: 35, y: proxy.size.height/2 - 18)
                }
                NavigationLink(value: NavigationDestination.settings) {
                    Image(systemName: "gear")
                }
                .roundButton()
                .position(x: proxy.size.width - 20, y: 20)
                NavigationLink(value: NavigationDestination.mapSettings) {
                    Image(systemName: "map")
                }
                .roundButton()
                .position(x: proxy.size.width - 20, y: (proxy.size.height - 40)/3 + 20)
                if !settings.followLocation{
                    Button(action: {
                        Settings.shared.followLocation = true
                        MapStatus.shared.setCenterCoordinate(LocationStatus.shared.location.coordinate)
                    }) {
                        Image(systemName: "record.circle")
                    }
                    .roundButton()
                    .position(x: proxy.size.width - 20, y: (proxy.size.height - 40)*2/3 + 20)
                }
                NavigationLink(value: NavigationDestination.trackStatus) {
                    Image(systemName: trackStatus.recording ? "figure.walk" : "figure.stand")
                }
                .roundButton()
                .position(x: proxy.size.width - 20, y: proxy.size.height - 20)
                Button(action: {
                    mapStatus.zoomIn()
                }) {
                    Image(systemName: "plus.circle")
                }
                .roundButton()
                .position(x: 20, y: (proxy.size.height - 40)*2/3 + 20)
                Button(action: {
                    mapStatus.zoomOut()
                }) {
                    Image(systemName: "minus.circle")
                }
                .roundButton()
                .position(x: 20, y: proxy.size.height - 20)
            }
            .clipped()
            .frame(maxWidth: .infinity)
        }
    }
        
}

#Preview {
    NavigationStack(){
        WatchMainView()
    }
}
