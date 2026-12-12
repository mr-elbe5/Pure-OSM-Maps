/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

struct MapView: View {
    
    @State var data = MapViewTiles.shared
    
    var body: some View {
        ZStack(alignment: .center){
            ForEach(data.tiles){ tile in
                if let image = tile.imageData, let uiImage = UIImage(data: image){
                    Image(uiImage: uiImage)
                        .frame(width: World.tileExtent, height: World.tileExtent)
                        .offset(x: tile.offsetX, y: tile.offsetY)
                }
                else{
                    Image("gear.grey")
                        .resizable()
                        .frame(width: World.tileExtent, height: World.tileExtent)
                        .offset(x: tile.offsetX, y: tile.offsetY)
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
    
}

#Preview {
    MapView()
}
