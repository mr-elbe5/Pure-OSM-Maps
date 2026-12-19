/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The vertical button menu on the right edge of the iOS map: zoom in/out,
/// reload tiles, toggle the center button, and start/pause/stop recording.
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
            if TrackStatus.shared.recording{
                Image(systemName: "figure.walk.motion")
                Button(action: {
                    TrackStatus.shared.pauseRecording()
                }) {
                    Image(systemName: "pause")
                }
                .roundButton()
                Spacer(minLength: space)
                Button(action: {
                    TrackStatus.shared.stopRecording()
                }) {
                    Image(systemName: "stop")
                }
                .roundButton()
            }
            else{
                Button(action: {
                    TrackStatus.shared.startRecording()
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
