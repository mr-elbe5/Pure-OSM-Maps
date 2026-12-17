/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

struct HelpView: View {
    
    @State var data = MapViewModel.shared
    
    var body: some View {
        ZStack(alignment: .center){
            Color.blue
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("help".localize())
    }
}
    
#Preview {
    HelpView()
}
