/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The vertical button menu on the right edge of the iOS map: zoom in/out,
/// reload tiles, and toggle the center button.
struct RightMenuView: View {
    
    @State var preparedRoute = PreparedRoute.shared
    
    let space = 20.0
    
    var body: some View {
        VStack(alignment: .center){
            Spacer(minLength: space/2)
            Button(action: {
                MapStatus.shared.zoomIn()
            }) {
                Image(systemName: "plus.circle")
            }
            .roundButton()
            Spacer(minLength: space)
            Button(action: {
                MapStatus.shared.zoomOut()
            }) {
                Image(systemName: "minus.circle")
            }
            .roundButton()
            Spacer(minLength: space)
            Button(action: {
                MapStatus.shared.refresh()
            }) {
                Image(systemName: "arrow.clockwise")
            }
            .roundButton()
            Spacer(minLength: space)
            Button(action: {
                Settings.shared.showCenterButton = !Settings.shared.showCenterButton
            }) {
                Image(systemName: "circle.dotted.circle")
            }
            .roundButton()
            if !PreparedRoute.shared.isEmpty{
                Spacer(minLength: space)
                Button(action: {
                    PreparedRoute.shared.isVisible = !PreparedRoute.shared.isVisible
                }) {
                    Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                }
                .roundButton()
            }
            Spacer(minLength: space/2)
        }
        // size the stack to its content instead of the offered space
        .grayMenu()
        .fixedSize()
    }
}

#Preview {
    NavigationStack(){
        MainView()
    }
}
