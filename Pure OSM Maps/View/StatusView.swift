/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

struct StatusView: View{
    
    @State var trackRecorder = TrackRecorder.shared
    
    var body: some View {
        VStack{
            HStack{
                if TrackRecorder.shared.recording{
                    Image(systemName: "figure.walk.motion")
                    Button(action: {
                        TrackRecorder.shared.stopRecording()
                    }) {
                        Image(systemName: "stop")
                    }
                    .roundButton()
                }
                else{
                    Button(action: {
                        TrackRecorder.shared.startRecording()
                    }) {
                        Image(systemName: "figure.walk.departure")
                    }
                    .roundButton()
                }
                if trackRecorder.recording{
                    Button(action: {
                        TrackRecorder.shared.stopRecording()
                    }) {
                        Text("stop")
                    }
                }
                else{
                    Button(action: {
                        TrackRecorder.shared.startRecording()
                    }) {
                        Text("start")
                    }
                }
                Spacer()
            }
            if TrackRecorder.shared.recording{
                HStack{
                    Text("test")
                    Spacer()
                }
            }
        }
        .padding(5)
        .background(Color(white: 1.0, opacity: 0.8))
        .cornerRadius(10)
    }
}

#Preview {
    NavigationStack(){
        MainView()
    }
}
