/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// Preloads the tiles of the visible map area for offline use.
///
/// The user picks the highest zoom level (8–16); tiles from
/// ``World/minZoom`` up to that level are counted and can be downloaded with
/// ``MapPreloader``. If the selected base map does not allow preloading
/// (e.g. OpenStreetMap), a hint is shown instead of the buttons.
///
/// - Note: The tile counts are computed only when the zoom selection changes,
///   so they show `0` until the user picks a level.
struct PreloadView: View {
    
    @State var settings = Settings.shared
    @State var maxZoom:Int = 0
    @State var preloader = MapPreloader()
    @State var mapSources = MapSources.shared
    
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
                Text("allTiles".localizeWithColon() + String(preloader.allPreloadTiles))
                Text("existingTiles".localizeWithColon() + String(preloader.existingTiles))
                Spacer(minLength: 20)
                if mapSources.tileSource.allowsPreload{
                    Button("startPreload".localize(), action:{
                        if !preloader.startDownload(){
                            print("download failed")
                        }
                    })
                    Button("cancelPreload".localize(), action:{
                        preloader.cancelDownload()
                    })
                }
                else{
                    Text("preloadNotAllowed".localize())
                        .hint()
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        #if os(watchOS)
        .navigationTitle("preloadTiles".localize())
        .navigationBarTitleDisplayMode(.automatic)
        #endif
    }
    
    /// Creates the tile region for the visible map area and the selected zoom
    /// range, and passes it to the preloader.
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
