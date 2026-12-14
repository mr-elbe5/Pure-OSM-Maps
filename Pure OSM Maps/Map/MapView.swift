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
            ZStack(alignment: .center){
                ForEach(data.mapTiles.tiles){ tile in
                    if let image = tile.imageData, let uiImage = UIImage(data: image){
                        Image(uiImage: uiImage)
                            .frame(width: World.tileExtent, height: World.tileExtent)
                            .offset(x: tile.offsetX, y: tile.offsetY)
                    }
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            if data.overlayTiles1 != nil{
                ZStack(alignment: .center){
                    ForEach(data.overlayTiles1!.tiles){ tile in
                        if let image = tile.imageData, let uiImage = UIImage(data: image){
                            Image(uiImage: uiImage)
                                .frame(width: World.tileExtent, height: World.tileExtent)
                                .offset(x: tile.offsetX, y: tile.offsetY)
                        }
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            }
            if data.overlayTiles2 != nil{
                ZStack(alignment: .center){
                    ForEach(data.overlayTiles2!.tiles){ tile in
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
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }
}
    
#Preview {
    MapView()
}
