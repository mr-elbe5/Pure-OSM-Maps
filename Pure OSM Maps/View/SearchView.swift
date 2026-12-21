/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The place search screen (iOS).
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
    
    func search(){
        let query = searchStatus.searchString
        if !query.isEmpty{
            searchStatus.save()
            Task{
                searchStatus.searchResults = (try? await Nominatim.search(query, nearby: false)) ?? []
            }
        }
    }
    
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
