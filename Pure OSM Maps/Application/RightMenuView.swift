/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

struct RightMenuView: View {
    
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
            Spacer(minLength: space)
            if TrackRecorder.shared.isTracking{
                Image(systemName: "figure.walk.motion")
                Button(action: {
                    TrackRecorder.shared.pauseRecording()
                }) {
                    Image(systemName: "pause")
                }
                .roundButton()
                Spacer(minLength: space)
                Button(action: {
                    TrackRecorder.shared.stopRecording()
                }) {
                    Image(systemName: "stop")
                }
                .roundButton()
            }
            else{
                Button(action: {
                    TrackRecorder.shared.startTrack()
                }) {
                    Image(systemName: "figure.walk.departure")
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
