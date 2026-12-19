/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// Track recording controls and live values (duration, distance, trackpoint
/// count). Used on the Watch.
struct TrackStatusView: View {
    
    @State var trackStatus = TrackStatus.shared
    @State var settings = Settings.shared
    
    @State private var showDeleteAlert = false
    @State private var showSaveAlert = false
    
    var body: some View {
            VStack(){
                Text("recordTrack".localize()).font(Font.headline)
                Spacer()
                if !trackStatus.recording{
                    Button("start".localize(), action: {
                        TrackStatus.shared.startRecording()
                    })
                    Spacer()
                }
                else{
                    if trackStatus.recording{
                        HStack{
                            Button("stop".localize(), action: {
                                TrackStatus.shared.stopRecording()
                            })
                        }
                        
                    }
                    else {
                        VStack{
                            HStack{
                                Button("resume".localize(), action: {
                                    TrackStatus.shared.resumeRecording()
                                })
                            }
                            HStack{
                                Button("save".localize(), action: {
                                    TrackStatus.shared.saveTrack(){ success in
                                        if success{
                                            TrackStatus.shared.reset()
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
                                        TrackStatus.shared.cancelTracking()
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
