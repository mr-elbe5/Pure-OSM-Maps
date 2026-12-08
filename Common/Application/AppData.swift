/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CoreLocation
import CloudKit
import OSLog

class AppData : Codable{
    
    static var storeKey = "appData"
    
    static var shared = AppData()
    
    static func load(){
        if let data: AppData = StatusManager.shared.getCodable(key: storeKey){
            Logger.debug("got \(data.tracks.count) local tracks")
            shared = data
        }
        else{
            shared = AppData()
        }
    }
    
    func save(){
        if StatusManager.shared.saveCodable(key: Self.storeKey, value: self){
            Logger.debug("saved \(tracks.count) local tracks")
        }
        else{
            Logger.error("could not save map items data to StatusManager")
        }
    }
    
    private enum CodingKeys: String, CodingKey {
        case tracks
    }
    
    var tracks: TrackList
    
    init(){
        tracks = TrackList()
    }
    
    required init(from decoder: Decoder) throws {
        let values: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        tracks = try values.decodeIfPresent(TrackList.self, forKey: .tracks) ?? TrackList()
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(tracks, forKey: .tracks)
    }
    
    func deleteAllData(){
        tracks.removeAll()
        FileManager.default.deleteAllFiles(dirURL: BasePaths.previewDirURL)
        save()
    }
    
    func deleteTrack(_ track: Track){
        track.prepareToDelete()
        tracks.remove(obj: track)
    }
    
}
