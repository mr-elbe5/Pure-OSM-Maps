/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// Draws the map tiles of all ``MapViewModel`` layers, stacked base map first.
///
/// Each tile is placed by its offset from the view center (see ``MapTile``).
/// Tiles without image data are left out.
///
/// During a pinch gesture all tiles are scaled around the view center by
/// ``MapStatus/magnification``.
struct MapView: View {

    @State var data = MapViewModel.shared
    @State var mapStatus = MapStatus.shared

    var body: some View {
        ZStack(alignment: .center){
            ForEach(data.layers){ layer in
                ZStack(alignment: .center){
                    ForEach(layer.tiles){ tile in
                        if let image = tile.imageData, let uiImage = UIImage(data: image){
                            Image(uiImage: uiImage)
                                .frame(width: World.tileExtent, height: World.tileExtent)
                                .offset(x: tile.offsetX, y: tile.offsetY)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
        }
        .scaleEffect(mapStatus.magnification, anchor: .center)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
    
#Preview {
    MapView()
}
