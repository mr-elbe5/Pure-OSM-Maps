/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The place search screen (iOS).
///
/// A text field for ``SearchStatus/searchString`` and the list of
/// ``SearchStatus/searchResults``. Tapping a result shows it on the map and
/// returns to the main screen.
struct SearchView: View {
    
    @State var data = MapViewModel.shared
    @State var searchStatus = SearchStatus.shared
    
    var body: some View {
        ScrollView{
            VStack(alignment: .center){
                Text("search".localize()).font(Font.headline)
                TextField("place".localize(), text: $searchStatus.searchString) .onSubmit {
                        search()
                    }
                    .border(.gray)
                    .padding(10)
                Button("go".localize()){
                    search()
                }
                if !searchStatus.searchResults.isEmpty{
                    ForEach(searchStatus.searchResults){ result in
                        VStack{
                            Button(result.displayName){
                                showResult(result)
                            }
                            .padding(10)
                        }
                        .background(Color(white: 0.95))
                        .cornerRadius(10)
                        .padding(5)
                    }
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
            
    }
    
    /// Saves the search text and searches Nominatim everywhere (not only
    /// nearby). Does nothing for an empty text. On an error the result list
    /// is emptied.
    func search(){
        let query = searchStatus.searchString
        if !query.isEmpty{
            searchStatus.save()
            Task{
                searchStatus.searchResults = (try? await Nominatim.search(query, nearby: false)) ?? []
            }
        }
    }
    
    /// Centers the map on a place and returns to the main screen.
    ///
    /// If the place has a bounding box, the zoom is set to fit it
    /// (see ``World/getZoomToFit(worldRect:scaledSize:)``); otherwise the zoom
    /// is kept. Places without a valid location are ignored.
    func showResult(_ place: Nominatim.Place){
        if let location = place.location{
            if let rect = place.mapRect{
                MapStatus.shared.moveToCoordinateAtZoom(location.coordinate, zoom: World.getZoomToFit(worldRect: rect, scaledSize: MapStatus.shared.getViewSize()))
            }
            else{
                MapStatus.shared.moveToCoordinate(location.coordinate)
            }
            NavigationModel.shared.popToRoot()
        }
    }
}
    
#Preview {
    NavigationStack{
        SearchView()
    }
}
