/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The place search screen (iOS).
struct SearchView: View {
    
    @State var data = MapViewModel.shared
    
    var body: some View {
        ScrollView{
            VStack(alignment: .center){
                Text("search".localize()).font(Font.headline)
                Color.green
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
    
#Preview {
    NavigationStack{
        SearchView()
    }
}
