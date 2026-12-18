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
                            NavigationLink(destination: TrackListView()) {
                                Image(systemName: "figure.walk")
                            }
                            .topButton()
                            NavigationLink(destination: SearchView()) {
                                Image(systemName: "magnifyingglass")
                            }
                            .topButton()
                        }
                        .fixedSize()
                        Spacer()
                        HStack{
                            NavigationLink(destination: MapSettingsView()) {
                                Image(systemName: "map")
                            }
                            .topButton()
                            NavigationLink(destination: SettingsView()) {
                                Image(systemName: "gear")
                            }
                            .topButton()
                            NavigationLink(destination: HelpView()) {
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
