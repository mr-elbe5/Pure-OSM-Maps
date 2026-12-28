/*
 Pure OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// Track recording controls and live values (duration, distance, trackpoint
/// count). Used on the Watch.
struct TrackStatusView: View {
    
    @State var trackStatus = TrackRecorder.shared
    @State var settings = Settings.shared
    
    @State private var showDeleteAlert = false
    @State private var showSaveAlert = false
    
    var body: some View {
            VStack(){
                Text("recordTrack".localize()).font(Font.headline)
                Spacer()
                if !trackStatus.recording{
                    Button("start".localize(), action: {
                        TrackRecorder.shared.startRecording()
                    })
                    Spacer()
                }
                else{
                    if trackStatus.recording{
                        HStack{
                            Button("stop".localize(), action: {
                                TrackRecorder.shared.stopRecording()
                            })
                        }
                        
                    }
                    else {
                        VStack{
                            HStack{
                                Button("save".localize(), action: {
                                    TrackRecorder.shared.saveTrack(){ success in
                                        if success{
                                            TrackRecorder.shared.reset()
                                        }
                                        else{
                                            showSaveAlert = true
                                        }
                                    }
                                })
                                .tint(.green)
                                .alert("couldNotSaveTrack".localize(), isPresented: $showSaveAlert) {
                                    Button("ok".localize()) {
                                    }
                                }
                                Button("delete".localize(), action: {
                                    showDeleteAlert = true
                                    
                                })
                                .tint(.red)
                                .alert("reallyDeleteTrack".localize(), isPresented: $showDeleteAlert) {
                                    Button("yes".localize()) {
                                        TrackRecorder.shared.cancelRecording()
                                    }
                                    Button("no".localize()) {
                                    }
                                }
                            }
                        }
                        
                    }
                    Spacer()
                    HStack{
                        Text("\("duration".localize()): \(trackStatus.durationString)")
                    }
                    HStack{
                        Text("\("distance".localize()): \(trackStatus.coveredDistance) m")
                    }
                    if settings.countTrackpoints{
                        HStack{
                            Text("\("trackpoints".localize()): \(trackStatus.trackpointCount)")
                        }
                    }
                }
    
                
        }
        
        
    }
    
}

#Preview {
    NavigationStack{
        TrackStatusView()
    }
}
