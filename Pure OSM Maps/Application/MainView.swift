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
            return ZStack(alignment: .topLeading){
                ZStack(alignment: .center){
                    MapView()
                        .background(Color(red: 0.949, green: 0.949, blue: 0.97, opacity: 1.0))
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                    MapDragLayer()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                TopMenuView()
                LeftMenuView()
                    .padding(10)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
                    .offset(x: 0, y: 50)
                RightMenuView()
                    .padding(10)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                    .offset(x: 0, y: 50)
            }
        }
    }
    
}

#Preview {
    NavigationStack(){
        MainView()
    }
}
