/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The iOS main screen: the map with its overlays and controls.
///
/// Layers from bottom to top: tiles (``MapView``), tracks and drag handling
/// (``MapTopLayer``), the location marker and the optional center button.
/// On top of these are overlays: the zoom menu (``RightMenuView``) on the
/// right, the accuracy indicator, a button that centers the map on the
/// current location, the ``TopMenuView``, and at the bottom the attribution
/// (``ContribLabel``) and the ``StatusView`` with the recording controls.
///
/// The view size is passed to ``MapStatus`` via `onGeometryChange`.
struct MainView: View {
    
    @State var mapStatus = MapStatus.shared
    @State var visibleTrack = VisibleTrack.shared
    @State var settings = Settings.shared
    
    var body: some View {
        ZStack{
            MapView()
                .background(Color(red: 0.949, green: 0.949, blue: 0.97, opacity: 1.0))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipped()
            MapTopLayer()
                .frame(maxWidth: .infinity, maxHeight: .infinity)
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
        }
        // 30pt wide menu, centered 20pt from the right edge
        .overlay(alignment: .trailing){
            RightMenuView()
                .padding(.trailing, 5)
        }
        // 50x10 indicator, centered at (40, 60)
        .overlay(alignment: .topLeading){
            AccuracyView()
                .padding(.leading, 15)
                .padding(.top, 55)
        }
        // 30x30 button, centered horizontally at y = 60
        .overlay(alignment: .top){
            Button(action: {
                Settings.shared.followLocation = false
                MapStatus.shared.moveToCurrentLocation()
            }) {
                Image(systemName: "record.circle")
            }
            .roundButton()
            .padding(.top, 45)
        }
        .overlay(alignment: .topLeading){
            TopMenuView()
        }
        .overlay(alignment: .bottom){
            VStack{
                ContribLabel()
                StatusView()
                    .padding(5)
            }
        }
        .frame(maxWidth: .infinity)
        // Reports the size outside of the body evaluation, initially and on every change
        .onGeometryChange(for: CGSize.self, of: { $0.size }) { size in
            mapStatus.updateViewSize(size)
        }
    }

}

#Preview {
    NavigationStack(){
        MainView()
    }
}
