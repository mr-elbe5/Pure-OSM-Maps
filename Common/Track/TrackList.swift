/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CoreLocation
import CloudKit

@Observable class TrackList : Codable{
    
    static var storeKey = "tracks"
    
    static var shared = TrackList()
    
    static func load(){
        if let data: TrackList = StatusManager.shared.getCodable(key: storeKey){
            print("got \(data.tracks.count) local tracks")
            shared = data
        }
        else{
            shared = TrackList()
        }
    }
    
    func save(){
        if StatusManager.shared.saveCodable(key: Self.storeKey, value: self){
            print("saved \(tracks.count) local tracks")
        }
        else{
            print("could not save map items data to StatusManager")
        }
    }
    
    private enum CodingKeys: String, CodingKey {
        case tracks
    }
    
    var tracks: [Track] = []
    
    init(){
    }
    
    required init(from decoder: Decoder) throws {
        let values: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        tracks = try values.decodeIfPresent([Track].self, forKey: .tracks) ?? [Track]()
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
