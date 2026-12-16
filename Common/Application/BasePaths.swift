/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation

struct BasePaths {
    
    static var tileDirURL = URL.documentsDirectory.appendingPathComponent("tiles")
    static var statusDirURL = URL.applicationSupportDirectory.appendingPathComponent("status")
    static var previewDirURL = URL.cachesDirectory.appendingPathComponent("previews")
    
    static func initializeDirs() {
        do{
            try FileManager.default.createDirectory(at: URL.applicationSupportDirectory, withIntermediateDirectories: true, attributes: nil)
            print("base dir is: \(URL.applicationSupportDirectory.path)")
            print("cache dir is: \(URL.cachesDirectory.path)")
            try FileManager.default.createDirectory(at: statusDirURL, withIntermediateDirectories: true, attributes: nil)
            //print("status dir is: \(statusDirURL.path)")
            try FileManager.default.createDirectory(at: tileDirURL, withIntermediateDirectories: true, attributes: nil)
            print("tile dir is: \(tileDirURL.path)")
            try FileManager.default.createDirectory(at: previewDirURL, withIntermediateDirectories: true, attributes: nil)
            //print("preview dir is: \(previewDirURL.path)")
        }
        catch{
            print("directories could not be created")
        }
    }
    
}
