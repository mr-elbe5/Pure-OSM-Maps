/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

struct MapSettingsView: View {
    
    @State var data = MapViewModel.shared
    
    var body: some View {
        ZStack(alignment: .center){
            Color.green
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("mapSettings".localize())
    }
}
    
#Preview {
    MapSettingsView()
}
