/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

struct TopMenuView: View {
    
    var body: some View {
        GeometryReader{ proxy in
            ZStack(alignment: .top){
                Color.white
                Button(action: {
                    MapStatus.shared.zoomIn()
                }) {
                    Image(systemName: "plus.circle")
                }
                .roundButton()
                .offset(x: -proxy.size.width/2 + 20, y: 0)
                Button(action: {
                    MapStatus.shared.zoomOut()
                }) {
                    Image(systemName: "minus.circle")
                }
                .roundButton()
                .offset(x: proxy.size.width/2 - 20, y: 0)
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
