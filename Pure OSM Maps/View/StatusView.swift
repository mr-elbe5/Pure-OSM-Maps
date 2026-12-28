/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The status panel at the bottom of the iOS map.
///
/// The top row shows the heading and altitude from ``LocationStatus`` and a
/// button that expands the recording controls (walking figure while
/// recording, standing figure otherwise).
///
/// The expanded part starts recording with ``TrackRecorder``, or, while
/// recording, shows duration, distance and (if
/// `Settings.shared.countTrackpoints` is on) the trackpoint count. Stopping
/// asks whether to save the track, dismiss it, or continue recording.
struct StatusView: View{
    
    @State var trackRecorder = TrackRecorder.shared
    @State var locationStatus = LocationStatus.shared
    @State var settings = Settings.shared
    /// Whether the recording controls are expanded.
    @State var showTracking = false
    /// Shows the save/dismiss/back alert after tapping stop.
    @State var showStoppingPopup = false
    /// Shows the confirmation that the track was saved.
    @State var showSavedPopup = false
    /// Shows the message that the track could not be saved.
    @State var showFailedPopup = false
    
    var body: some View {
        VStack{
            HStack{
                Image(systemName: "safari")
                    .padding(.leading, 10)
                Text("\(Int(locationStatus.direction))°")
                Image(systemName: "mountain.2.circle")
                Text("\(Int(locationStatus.location.altitude)) m")
                Spacer()
                Button(action: {
                    showTracking.toggle()
                }) {
                    if TrackRecorder.shared.recording{
                        Image(systemName: "figure.walk")
                    }
                    else{
                        Image(systemName: "figure.stand")
                    }
                }
                .roundButton()
                .padding(.trailing, 5)
            }
            Spacer()
            if showTracking{
                VStack(alignment: .leading){
                    HStack{
                        if TrackRecorder.shared.recording{
                            Button(action: {
                                showStoppingPopup = true
                            }) {
                                Image(systemName: "figure.walk.arrival")
                                Text("stop")
                            }
                            .roundButton()
                            .padding(.leading, 10)
                            .alert(
                                "trackRecording",
                                isPresented: $showStoppingPopup
                            ) {
                                Button("saveTrack", role: .confirm) {
                                    trackRecorder.saveTrack(){ success in
                                        Task{
                                            if success{
                                                // the next recording starts a new track
                                                trackRecorder.reset()
                                                showSavedPopup = true
                                            }
                                            else{
                                                showFailedPopup = true
                                            }
                                        }
                                    }
                                }
                                Button("dismissTrack", role: .destructive) {
                                    trackRecorder.reset()
                                    VisibleTrack.shared.reset()
                                }
                                Button("back", role: .cancel) {
                                }
                            }
                        }
                        else{
                            Button(action: {
                                TrackRecorder.shared.startRecording()
                            }) {
                                Image(systemName: "figure.walk.departure")
                                Text("start")
                            }
                            .roundButton()
                            .padding(.leading, 10)
                        }
                        Spacer()
                    }
                    if TrackRecorder.shared.recording{
                        Spacer()
                        HStack{
                            Text("\("duration".localize()): \(trackRecorder.durationString)")
                        }
                        .padding(.leading, 10)
                        HStack{
                            Text("\("distance".localize()): \(trackRecorder.coveredDistance) m")
                        }
                        .padding(.leading, 10)
                        if settings.countTrackpoints{
                            HStack{
                                Text("\("trackpoints".localize()): \(trackRecorder.trackpointCount)")
                            }
                            .padding(.leading, 10)
                        }
                    }
                }
                
                
            }
        }
        .alert("trackSaved", isPresented: $showSavedPopup){
            Button("ok", role: .confirm) {
            }
        }
        .alert("trackNotSaved", isPresented: $showFailedPopup){
            Button("ok", role: .confirm) {
            }
        }
        .frame(maxWidth: .infinity)
        .fixedSize(horizontal: false, vertical: true)
        .background(Color(white: 1.0, opacity: 0.8))
        .cornerRadius(10)
    }
}

#Preview {
    NavigationStack(){
        MainView()
    }
}
