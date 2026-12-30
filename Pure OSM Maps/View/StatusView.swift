/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The status panel at the bottom of the iOS map.
///
/// The top row shows the heading and altitude from ``LocationStatus`` and
/// two buttons that expand the route row and the recording controls
/// (walking figure while recording, standing figure otherwise).
///
/// The route row shows the ``Route``'s distance, climb and descent, and
/// buttons to show or hide it (showing also moves the map to it), unload it,
/// and import a GPX file as route. Each change of the route is saved.
///
/// The recording controls start recording with ``TrackRecorder``, or, while
/// recording, show duration, distance and (if
/// `Settings.shared.countTrackpoints` is on) the trackpoint count. Stopping
/// asks whether to save the track, dismiss it, or continue recording.
struct StatusView: View{
    
    @State var trackRecorder = TrackRecorder.shared
    @State var locationStatus = LocationStatus.shared
    @State var route = Route.shared
    @State var settings = Settings.shared
    /// Whether the recording controls are expanded.
    @State var showTrackStatus = false
    /// Whether the route controls are expanded.
    @State var showRouteStatus = false
    /// Shows the save/dismiss/back alert after tapping stop.
    @State var showStoppingPopup = false
    /// Shows the confirmation that the track was saved.
    @State var showSavedPopup = false
    /// Shows the message that the track could not be saved.
    @State var showFailedPopup = false
    /// Shows the file picker for importing a GPX file as route.
    @State private var showFileImporter = false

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
                    showRouteStatus.toggle()
                }) {
                    Image(systemName: "point.topleft.down.to.point.bottomright.curvepath")
                }
                .iconButton()
                .padding(.trailing, 5)
                Button(action: {
                    showTrackStatus.toggle()
                }) {
                    if TrackRecorder.shared.recording{
                        Image(systemName: "figure.walk")
                    }
                    else{
                        Image(systemName: "figure.stand")
                    }
                }
                .iconButton()
                .padding(.trailing, 5)
            }
            Spacer()
            if showRouteStatus{
                HStack{
                    Text("route".localizeWithColon())
                        .padding(.leading, 10)
                    if !route.isEmpty{
                        Text("\(Int(route.distance)) m")
                        Image(systemName: "arrow.right")
                        Text("\(Int(route.upDistance)) m")
                        Image(systemName: "arrow.up")
                        Text("\(Int(route.downDistance)) m")
                        Image(systemName: "arrow.down")
                    }
                    Spacer()
                    if !route.isEmpty{
                        Button(action: {
                            route.isVisible = !route.isVisible
                            if route.isVisible{
                                route.moveMapToRoute()
                            }
                            route.save()
                        }) {
                            Image(systemName: route.isVisible ? "eye.slash.circle" : "eye.circle")
                        }
                        .iconButton()
                        Button(action: {
                            unloadRoute()
                        }) {
                            Image(systemName: "trash")
                                .foregroundColor(.red)
                        }
                        .iconButton()
                    }
                    Button(action: {
                        showFileImporter = true
                    }) {
                        Image(systemName: "square.and.arrow.down")
                            .padding(.trailing, 10)
                    }
                    .iconButton()
                }
            }
            if showTrackStatus{
                VStack(alignment: .leading){
                    HStack{
                        Text("track".localizeWithColon())
                            .padding(.leading, 10)
                        if TrackRecorder.shared.recording{
                            Button(action: {
                                showStoppingPopup = true
                            }) {
                                Text("stop".localize())
                            }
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
                                }
                                Button("back", role: .cancel) {
                                }
                            }
                        }
                        else{
                            Button(action: {
                                TrackRecorder.shared.startRecording()
                            }) {
                                Text("start".localize())
                            }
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
        .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.gpx]) { result in
            switch result {
            case .success(let url):
                loadRoute(from: url)
            case .failure(let error):
                print("could not import gpx file: \(error.localizedDescription)")
            }
        }
    }
    
    /// Imports a picked GPX file as route, saves it and moves the map to it.
    /// The file is not added to the track list. Files without trackpoints
    /// are silently ignored.
    func loadRoute(from url: URL){
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing {
                url.stopAccessingSecurityScopedResource()
            }
        }
        Track.loadFromFile(gpxUrl: url) { track in
            track.updateFromTrackpoints()
            route.setTrack(track)
            route.save()
            route.moveMapToRoute()
        }
    }

    /// Removes the route and saves the empty route.
    func unloadRoute(){
        route.reset()
        route.save()
    }
}

#Preview {
    NavigationStack(){
        MainView()
    }
}
