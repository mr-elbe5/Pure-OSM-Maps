/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

struct PreloadView: View {
    
    @State var settings = Settings.shared
    @State var maxZoom:Int = 0
    @State var preloader = MapPreloader()
    
    var body: some View {
        ScrollView {
            VStack(alignment: Statics.scrollAlignment) {
                Picker("maxZoom".localizeWithColon(), selection: $maxZoom) {
                    // zoom from 8 .. 16
                    ForEach(0..<9) { i in
                        Text(String(i + 8))
                    }
                }
                .defaultPickerStyle()
                .onChange(of: maxZoom) { oldValue, newValue in
                    setTileGrid()
                }
                Text("allTiles".localize() + ":" + String(preloader.allPreloadTiles))
                Text("existingTiles".localize() + ":" + String(preloader.existingTiles))
                Spacer(minLength: 20)
                Button("startPreload".localize(), action:{
                    if !preloader.startDownload(){
                        print("download failed")
                    }
                })
                Button("cancelPreload".localize(), action:{
                    preloader.cancelDownload()
                })
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        #if os(watchOS)
        .navigationTitle("preloadTiles".localize())
        .navigationBarTitleDisplayMode(.automatic)
        #endif
    }
    
    func setTileGrid(){
        let coordinateRegion = MapStatus.shared.coordinateRegion
        let tileRegion = TileRegion(coordinateRegion: coordinateRegion, minZoom: World.minZoom, maxZoom: 8 + maxZoom)
        preloader.setTileRegion(tileRegion)
    }
}
    
#Preview {
    NavigationStack{
        PreloadView()
    }
}
