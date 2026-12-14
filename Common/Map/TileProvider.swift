/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation
import OSLog

class TileProvider{
    
    static var shared = TileProvider()
    
    init(){
    }
    
    nonisolated func loadData(fileUrl: URL, tileUrl: URL) async -> Data? {
        if let fileData = FileManager.default.contents(atPath: fileUrl.path) {
            return fileData
        }
        let request = URLRequest(url: tileUrl, cachePolicy: .reloadIgnoringCacheData, timeoutInterval: 20.0)
        guard let data = await fetch(request: request) else { return nil }
        saveFile(data: data, fileUrl: fileUrl)
        return data
    }
    
    nonisolated func fetch(request: URLRequest, tries: Int = 1) async -> Data? {
        do {
            print("loading tile from \(request.url!)")
            let (data, response) = try await URLSession.shared.data(for: request)
            if let http = response as? HTTPURLResponse {
                if http.statusCode == 200 { return data }
                if (400..<500).contains(http.statusCode) {
                    print("loading tile from \(request.url!) failed: \(http.statusCode)")
                    return nil }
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
    
    nonisolated func saveFile(data: Data, fileUrl: URL){
        do {
            try FileManager.default.createDirectory(at: fileUrl.deletingLastPathComponent(),
                                                    withIntermediateDirectories: true)
            try data.write(to: fileUrl, options: .atomic)
        } catch {
            print("Saving tile:", error.localizedDescription)
        }
    }
    
    func tileSourcesChanged(){
        assertTileDirectories()
    }
    
    func resetTileDirectories(){
        FileManager.default.deleteFile(url: BasePaths.tileDirURL)
        assertTileDirectories()
    }
    
    func assertTileDirectories(){
        TileSources.shared.assertTileDirs()
        OverlayTileSources.shared.assertTileDirs()
    }
    
    func deleteTiles(dirURL: URL){
        let count = FileManager.default.deleteAllFiles(dirURL: dirURL)
        Logger.info("TileProvider \(count) tiles deleted")
    }
    
}

