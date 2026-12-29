/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The list of saved tracks (iOS), with preview images and GPX import.
struct TrackListView: View {

    @State private var trackList = TrackList.shared
    @State private var showFileImporter = false

    var body: some View {
        VStack{
            ScrollView {
                LazyVStack(spacing: 12) {
                    ForEach(trackList.tracks) { track in
                        ItemCard(track: track)
                            .padding(.horizontal)
                    }
                }
                .scrollTargetLayout()
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("tracks".localize())
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button(action: {
                    importTrack()
                }) {
                    Image(systemName: "square.and.arrow.down")
                }
            }
        }
        .fileImporter(isPresented: $showFileImporter, allowedContentTypes: [.gpx]) { result in
            switch result {
            case .success(let url):
                loadTrack(from: url)
            case .failure(let error):
                print("could not import gpx file: \(error.localizedDescription)")
            }
        }
    }

    /// Opens the file picker for GPX files.
    func importTrack(){
        showFileImporter = true
    }

    /// Imports a picked GPX file, creates its preview, and adds it to the
    /// track list. Files without trackpoints are silently ignored.
    func loadTrack(from url: URL){
        let accessing = url.startAccessingSecurityScopedResource()
        defer {
            if accessing {
                url.stopAccessingSecurityScopedResource()
            }
        }
        Track.loadFromFile(gpxUrl: url) { track in
            track.assertPreview()
            trackList.tracks.append(track)
            trackList.save()
        }
    }
    
    /// One track in the list: name, date, actions and preview image.
    struct ItemCard: View{
        
        var track: Track
        /// Shows the confirmation that the route was sent to the Watch.
        @State private var showSentPopup = false
        /// Shows the message that the route could not be sent to the Watch.
        @State private var showNotSentPopup = false
        
        var body: some View {
            VStack(alignment: .center){
                Text(track.name)
                Text(track.startTime.dateTimeString)
                HStack{
                    Text("distance".localize())
                    Spacer(minLength: 10)
                    Text("\(Int(track.distance)) m")
                }
                HStack{
                    Text("upHill".localize())
                    Spacer(minLength: 10)
                    Text("\(Int(track.upDistance)) m")
                }
                HStack{
                    Text("downHill".localize())
                    Spacer(minLength: 10)
                    Text("\(Int(track.downDistance)) m")
                }
                HStack{
                    Text("duration".localize())
                    Spacer(minLength: 10)
                    Text(track.durationString)
                }
                HStack{
                    Text(track.startTime.dateString)
                    Spacer()
                    HStack{
                        Button(action: {
                            showOnMap(track)
                        }) {
                            Image(systemName: "map")
                        }
                        .roundButton()
                        Button(action: {
                            sendToWatch(track)
                        }) {
                            Image(systemName: "applewatch")
                        }
                        .roundButton()
                        NavigationLink(value: NavigationDestination.editTrack(track)) {
                            Image(systemName: "pencil")
                        }
                        .roundButton()
                        Button(action: {
                            export(track)
                        }) {
                            Image(systemName: "square.and.arrow.up")
                        }
                        .roundButton()
                        Button(action: {
                            delete(track)
                        }) {
                            Image(systemName: "trash")
                        }
                        .roundButton()
                    }
                    .fixedSize()
                    .grayMenu()
                }
                if track.previewExists, let image = track.getPreview(){
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                }
            }
            .alert("routeSentToWatch", isPresented: $showSentPopup){
                Button("ok", role: .confirm) {
                }
            }
            .alert("routeNotSentToWatch", isPresented: $showNotSentPopup){
                Button("ok", role: .confirm) {
                }
            }
        }
        
        /// Shows the track on the map as prepared route, centers the map on
        /// it, and returns to the map.
        func showOnMap(_ track: Track){
            PreparedRoute.shared.setTrack(track)
            track.updateCoordinateRegion()
            if let coordinate = track.centerCoordinate{
                MapStatus.shared.moveToCoordinate(coordinate)
            }
            NavigationModel.shared.popToRoot()
        }
        
        /// Uploads the track to the Watch, where it becomes the prepared route.
        func sendToWatch(_ track: Track){
            WatchConnector.shared.sendTrack(track){ success in
                if success{
                    showSentPopup = true
                }
                else{
                    showNotSentPopup = true
                }
            }
        }
        
        func export(_ track: Track){
            
        }
        
        func delete(_ track: Track){
            
        }
        
    }

}

#Preview {
    NavigationStack{
        TrackListView()
    }
}
