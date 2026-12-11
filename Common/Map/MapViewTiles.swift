/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation
import OSLog

@Observable class MapViewTiles{
    
    static var shared = MapViewTiles()
    
    var tiles: [Tile] = []
    
    init(){
    }
    
    private var loading: Set<UUID> = []
    
    func loadTileImages() {
        for tile in tiles where tile.imageData == nil {
            let id = tile.id
            loading.insert(id)
            let fileUrl = tile.fileUrl        // read on main actor
            let tileUrl = tile.tileUrl
            Task {
                defer { loading.remove(id) }
                guard let data = await Self.loadData(fileUrl: fileUrl, tileUrl: tileUrl) else { return }
                if let index = tiles.firstIndex(where: { $0.id == id }) {
                    tiles[index].imageData = data
                }
            }
        }
    }
    
    nonisolated private static func loadData(fileUrl: URL, tileUrl: URL) async -> Data? {
        if let fileData = FileManager.default.contents(atPath: fileUrl.path) {
            return fileData
        }
        let request = URLRequest(url: tileUrl, cachePolicy: .reloadIgnoringCacheData, timeoutInterval: 20.0)
        guard let data = await fetch(request: request) else { return nil }
        do {
            try FileManager.default.createDirectory(at: fileUrl.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            try data.write(to: fileUrl, options: .atomic)
        } catch {
            print("Saving tile:", error.localizedDescription)
        }
        return data
    }
    
    nonisolated private static func fetch(request: URLRequest, tries: Int = 1) async -> Data? {
        do {
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse {
                if http.statusCode == 200 { return data }
                if (400..<500).contains(http.statusCode) { return nil }
            }
        } catch let error as URLError where error.code == .cancelled {
            return nil
        } catch {
            print("Failed:", error)
        }
        if tries >= 3 || Task.isCancelled { return nil }
        do { try await Task.sleep(for: .seconds(1)) } catch { return nil }
        return await fetch(request: request, tries: tries + 1)
    }
    
    struct Tile: Identifiable{
        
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
        
    }
}

