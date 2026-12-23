/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The black menu bar at the top of the iOS map: search and tracks on the
/// left; map settings, settings and help on the right.
struct TopMenuView: View {
    
    var body: some View {
        // Full width without a GeometryReader: its size can be invalid during
        // layout, which caused "Invalid frame dimension" warnings.
        ZStack(alignment: .topLeading){
            Color.black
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
        .frame(maxWidth: .infinity)
        .frame(height: 30)
    }
    
}

#Preview {
    NavigationStack(){
        MainView()
    }
}
