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
            if setMapSize(size: proxy.size){
                ZStack(alignment: .center){
                    MapView()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .clipped()
                    MapDragLayer()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                }
            }
        }
    }
    
    func setMapSize(size: CGSize) -> Bool{
        print("proxy size: \(size.width),\(size.height)")
        MapStatus.shared.updateViewSize(size)
        return true
    }
        
}

#Preview {
    NavigationStack(){
        MainView()
    }
}
