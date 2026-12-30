/*
 Pure OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The Watch main screen: the map with location marker, accuracy, heart rate
/// and altitude, plus buttons along the edges for settings, map settings,
/// route, track recording, zoom and re-centering.
///
/// The map is in a `ZStack`; the indicators and buttons are overlays: heart
/// rate at the top, altitude at the bottom, zoom and re-center buttons on the
/// left, and the navigation buttons (settings, map settings, route, track) on
/// the right. The re-center button appears only while the map does not
/// follow the location; it turns following back on and moves the map to the
/// current location.
///
/// The view size is passed to ``MapStatus`` via `onGeometryChange`.
struct WatchMainView: View {
    
    @State var trackStatus = TrackRecorder.shared
    @State var healthStatus = WatchHealthStatus.shared
    @State var settings = Settings.shared
    @State var mapStatus = MapStatus.shared
    
    var body: some View {
        // The map layers are an overlay of a clear, screen-filling view, so the
        // fixed-size tiles (larger than the screen) don't affect the layout size
        Color.clear
            .overlay{
                ZStack{
                    MapView()
                        .background(.secondary)
                        .focusable()
                    MapTopLayer()
                    if settings.showCurrentLocation{
                        LocationView()
                            .offset(mapStatus.currentLocationOffset)
                    }
                }
            }
            .clipped()
        // 50x10 indicator, 40pt from the left and 15pt from the top
        .overlay(alignment: .topLeading){
            AccuracyView()
                .padding(.leading, 40)
                .padding(.top, 15)
        }
        .overlay(alignment: .top){
            if settings.showHeartRate, healthStatus.isMonitoring{
                ZStack{
                    Text("❤️")
                        .font(.system(size: 12))
                    Text("\(Int(healthStatus.heartRate))")
                        .font(.system(size: 16))
                        .foregroundColor(.black)
                        .offset(x: 20)
                }
                .frame(height: 40)
            }
        }
        .overlay(alignment: .bottom){
            if settings.showCurrentLocation {
                ZStack{
                    Image(systemName: "triangle.bottomhalf.filled")
                        .foregroundColor(.black)
                    Text("\(Int(LocationStatus.shared.location.altitude)) m")
                        .font(.system(size: 16))
                        .foregroundColor(.black)
                        .offset(x: 35, y: 0)
                }
                .frame(height: 40)
                .offset(x: 0, y: -10)
            }
        }
        .overlay(alignment: .trailing){
            VStack(spacing: 0){
                Spacer()
                NavigationLink(value: NavigationDestination.settings) {
                    Image(systemName: "gear")
                }
                .roundButton()
                Spacer()
                NavigationLink(value: NavigationDestination.mapSettings) {
                    Image(systemName: "map")
                }
                .roundButton()
                Spacer()
                NavigationLink(value: NavigationDestination.routeStatus) {
                    Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                }
                .roundButton()
                Spacer()
                NavigationLink(value: NavigationDestination.trackStatus) {
                    Image(systemName: trackStatus.recording ? "figure.walk" : "figure.stand")
                }
                .roundButton()
                Spacer()
            }
            .padding(5)
        }
        .overlay(alignment: .leading){
            VStack(spacing: 10){
                Button(action: {
                    mapStatus.zoomIn()
                }) {
                    Image(systemName: "plus.circle")
                }
                .roundButton()
                Button(action: {
                    mapStatus.zoomOut()
                }) {
                    Image(systemName: "minus.circle")
                }
                .roundButton()
                if !settings.followLocation{
                    Button(action: {
                        Settings.shared.followLocation = true
                        MapStatus.shared.moveToCoordinate(LocationStatus.shared.location.coordinate)
                    }) {
                        Image(systemName: "record.circle")
                    }
                    .roundButton()
                }
            }
            .padding(5)
        }
        // Fills the whole screen, independent of whether tiles are loaded
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .ignoresSafeArea()
        // Reports the size outside of the body evaluation, initially and on every change
        .onGeometryChange(for: CGSize.self, of: { $0.size }) { size in
            mapStatus.updateViewSize(size)
        }
    }

}

#Preview {
    NavigationStack(){
        WatchMainView()
    }
}
