/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

struct MainView: View {
    
    @State var mapStatus = MapStatus.shared
    
    var body: some View {
        GeometryReader{ proxy in
            mapStatus.updateViewSize(proxy.size)
            return ZStack(alignment: .center){
                MapView()
                    .background(Color(red: 0.949, green: 0.949, blue: 0.97, opacity: 1.0))
                    .frame(width: proxy.size.width, height: proxy.size.height)
                    .clipped()
                MapDragLayer()
                    .frame(width: proxy.size.width, height: proxy.size.height)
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
        }
    }
    
}

#Preview {
    NavigationStack(){
        MainView()
    }
}
