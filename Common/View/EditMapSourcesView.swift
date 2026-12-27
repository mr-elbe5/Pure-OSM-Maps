/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

struct EditMapSourcesView: View {
    
    @State var mapSources: MapSources = MapSources.shared
    @State var newTileSource: String = ""
    @State var newTileSourceName: String = ""
    @State var newOverlaySource: String = ""
    @State var newOverlaySourceName: String = ""
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading) {
                Text("mapSources".localizeWithColon()).font(Font.headline)
                Spacer(minLength: 10)
                ForEach(mapSources.tileSources){ tileSource in
                    HStack{
                        Text(tileSource.displayName)
                        Spacer(minLength: 10)
                        Button(action: {
                            MapSources.shared.removeTileSource(tileSource)
                        }) {Image(systemName: "trash").foregroundColor(.red)
                        }
                    }
                }
                Spacer(minLength: 10)
                Text("newTemplate".localize()).font(Font.headline)
                HStack{
                    Text("url".localizeWithColon())
                    TextField("https://".localize(), text: $newTileSource)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .border(.gray)
                    Text("/{z}/{x}/{y}.png")
                    Spacer()
                }
                .padding(10)
                HStack{
                    Text("name".localizeWithColon())
                    TextField("myTemplate", text: $newTileSourceName)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .border(.gray)
                }
                .padding(10)
                Button("addMapSource".localize()){
                    if !newTileSourceName.isEmpty, let testUrl = URL(string: newTileSource + "/0/0/0.png"){
                        Task{
                            if await MapSources.checkURL(testUrl){
                                let tileSource = TileSource(name: newTileSourceName.lowercased(), displayName: newTileSourceName, templateUrl: newTileSource + "/{z}/{x}/{y}.png")
                                MapSources.shared.addTileSource(tileSource)
                                newTileSource = ""
                                newTileSourceName = ""
                            }
                        }
                    }
                }
                Spacer(minLength: 10)
                Text("overlaySources".localizeWithColon()).font(Font.headline)
                Spacer(minLength: 10)
                ForEach(mapSources.overlaySources){ overlaySource in
                    HStack{
                        Text(overlaySource.displayName)
                        Spacer(minLength: 10)
                        Button(action: {
                            MapSources.shared.removeOverlaySource(overlaySource)
                        }) {Image(systemName: "trash").foregroundColor(.red)
                        }
                    }
                }
                Spacer(minLength: 10)
                Text("newOverlay".localize()).font(Font.headline)
                HStack{
                    Text("url".localizeWithColon())
                    TextField("https://".localize(), text: $newOverlaySource)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .border(.gray)
                    Text("/{z}/{x}/{y}.png")
                    Spacer()
                }
                .padding(10)
                HStack{
                    Text("name".localizeWithColon())
                    TextField("myOverlay", text: $newOverlaySourceName)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .border(.gray)
                }
                .padding(10)
                Button("addOverlaySource".localize()){
                    if !newOverlaySourceName.isEmpty, let testUrl = URL(string: newOverlaySource + "/0/0/0.png"){
                        Task{
                            if await MapSources.checkURL(testUrl){
                                let tileSource = TileSource(name: newOverlaySourceName.lowercased(), displayName: newOverlaySourceName, templateUrl: newOverlaySource + "/{z}/{x}/{y}.png")
                                MapSources.shared.addOverlaySource(tileSource)
                                newOverlaySource = ""
                                newOverlaySourceName = ""
                            }
                        }
                    }
                }
            }
        }
        .padding(Statics.defaultPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .defaultNavStyle("editMapSources".localize())
    }
}
    
#Preview {
    NavigationStack{
        EditMapSourcesView()
    }
}

