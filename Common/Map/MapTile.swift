/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import OSLog

struct MapTile: Identifiable{
    
    static let zero = MapTile(zoom: 0, x: 0, y: 0, tileSource: .defaultTileSource)
    
    static func tileSourcesChanged(){
        assertTileDirectories()
    }
    
    static func resetTileDirectories(){
        FileManager.default.deleteFile(url: BasePaths.tileDirURL)
        assertTileDirectories()
    }
    
    static func assertTileDirectories(){
        TileSources.shared.assertTileDirs()
        OverlayTileSources.shared.assertTileDirs()
    }
    
    static func deleteTiles(dirURL: URL){
        let count = FileManager.default.deleteAllFiles(dirURL: dirURL)
        Logger.info("MapTile \(count) tiles deleted")
    }
    
    let id: UUID
    
    let x: Int
    let y: Int
    let zoom: Int
    let tileSource: TileSource
    
    var imageData : Data? = nil
    
    var offsetX: CGFloat = 0.0
    var offsetY: CGFloat = 0.0
    
    var fileUrl: URL{
        BasePaths.tileDirURL.appendingPathComponent(tileSource.name).appendingPathComponent("\(shortDescription).png")
    }
    
    var fileExists: Bool{
        FileManager.default.fileExists(atPath: fileUrl.path)
    }
    
    var tileUrl: URL{
        URL(string: tileSource.templateUrl.replacingOccurrences(of: "{z}", with: String(zoom)).replacingOccurrences(of: "{x}", with: String(x)).replacingOccurrences(of: "{y}", with: String(y)))!
    }
    
    var shortDescription : String{
        "\(zoom)-\(x)-\(y)"
    }
    
    init(zoom: Int, x: Int, y: Int, tileSource: TileSource){
        id = UUID()
        self.zoom = zoom
        self.x = x
        self.y = y
        self.tileSource = tileSource
    }
    
    mutating func setOffset(offsetX: CGFloat, offsetY: CGFloat){
        self.offsetX = offsetX
        self.offsetY = offsetY
    }
    
    mutating func changeOffset(by delta: CGSize){
        self.offsetX += delta.width
        self.offsetY += delta.height
    }
    
}

typealias MapTileList = [MapTile]
