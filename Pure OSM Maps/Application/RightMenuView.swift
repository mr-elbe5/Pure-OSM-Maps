/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

struct RightMenuView: View {
    
    var body: some View {
        VStack(alignment: .center){
            Button(action: {
                MapStatus.shared.zoomIn()
            }) {
                Image(systemName: "plus.circle")
            }
            .roundButton()
            Button(action: {
                MapStatus.shared.zoomOut()
            }) {
                Image(systemName: "minus.circle")
            }
            .roundButton()
        }
        // size the stack to its content instead of the offered space
        .fixedSize()
    }
    
}

#Preview {
    NavigationStack(){
        MainView()
    }
}
