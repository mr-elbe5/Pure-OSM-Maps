/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The black menu bar at the top of the iOS map: tracks and search on the
/// left; map settings, settings and help on the right.
struct TopMenuView: View {
    
    var body: some View {
        GeometryReader{ proxy in
            ZStack(alignment: .topLeading){
                Color.black
                ZStack(alignment: .topLeading){
                    HStack{
                        HStack{
                            NavigationLink(value: NavigationDestination.search) {
                                Image(systemName: "magnifyingglass")
                            }
                            .topButton()
                            NavigationLink(value: NavigationDestination.trackList) {
                                Image(systemName: "figure.walk")
                            }
                            .topButton()
                        }
                        .fixedSize()
                        Spacer()
                        HStack{
                            NavigationLink(value: NavigationDestination.mapSettings) {
                                Image(systemName: "map")
                            }
                            .topButton()
                            NavigationLink(value: NavigationDestination.settings) {
                                Image(systemName: "gear")
                            }
                            .topButton()
                            NavigationLink(value: NavigationDestination.help) {
                                Image(systemName: "info")
                            }
                            .topButton()
                        }
                        .fixedSize()
                    }
                }
            }
            .frame(width: proxy.size.width, height: 30)
        }
    }
    
}

#Preview {
    NavigationStack(){
        MainView()
    }
}
