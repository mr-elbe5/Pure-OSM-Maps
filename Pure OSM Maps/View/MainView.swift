/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The iOS main screen: the map with its overlays and controls.
///
/// Layers from bottom to top: tiles (``MapView``), track and drag handling
/// (``MapTopLayer``), the location marker, the zoom/recording menu
/// (``RightMenuView``) on the right, the accuracy indicator, a button that
/// centers the map on the current location, and the ``TopMenuView``.
///
/// - Note: The view size is passed to ``MapStatus`` inside the
///   `GeometryReader` body. Changing observed state during a view update can
///   cause SwiftUI runtime warnings and extra redraws; `onGeometryChange`
///   would avoid that.
struct MainView: View {
    
    @State var mapStatus = MapStatus.shared
    @State var visibleTrack = VisibleTrack.shared
    @State var settings = Settings.shared
    
    var body: some View {
        GeometryReader{ proxy in
            mapStatus.updateViewSize(proxy.size)
            return ZStack(alignment: .topLeading){
                ZStack(alignment: .center){
                    MapView()
                        .background(Color(red: 0.949, green: 0.949, blue: 0.97, opacity: 1.0))
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                    MapTopLayer()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                    if settings.showCurrentLocation{
                        LocationView()
                            .offset(mapStatus.currentLocationOffset)
                    }
                    if settings.showCenterButton{
                        Button(action: {
                            
                        }) {
                            Image(systemName: "circle.dotted.circle")
                        }
                        .roundButton()
                    }
                    RightMenuView()
                        .offset(x: proxy.size.width/2 - 20, y: 0)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                AccuracyView()
                    .position(x: 40, y: 60)
                Button(action: {
                    Settings.shared.followLocation = false
                    MapStatus.shared.moveToCurrentLocation()
                }) {
                    Image(systemName: "record.circle")
                }
                .roundButton()
                .position(x: proxy.size.width/2, y: 60)
                TopMenuView()
            }
        }
    }
    
}

#Preview {
    NavigationStack(){
        MainView()
    }
}
