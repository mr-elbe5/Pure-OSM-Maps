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
        }
    }
        
}

#Preview {
    NavigationStack(){
        MainView()
    }
}
