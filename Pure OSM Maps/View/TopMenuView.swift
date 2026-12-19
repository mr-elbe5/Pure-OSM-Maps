/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

struct TopMenuView: View {
    
    var body: some View {
        GeometryReader{ proxy in
            ZStack(alignment: .topLeading){
                Color.black
                ZStack(alignment: .topLeading){
                    HStack{
                        HStack{
                            NavigationLink(value: NavigationDestination.trackList) {
                                Image(systemName: "figure.walk")
                            }
                            .topButton()
                            NavigationLink(value: NavigationDestination.search) {
                                Image(systemName: "magnifyingglass")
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
