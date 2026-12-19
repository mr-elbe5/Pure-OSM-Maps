/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The help screen (iOS).
struct HelpView: View {
    
    @State var data = MapViewModel.shared
    
    var body: some View {
        ScrollView{
            VStack(alignment: .center){
                Color.green
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("help".localize())
        .navigationBarTitleDisplayMode(.automatic)
    }
}
    
#Preview {
    NavigationStack{
        HelpView()
    }
}
