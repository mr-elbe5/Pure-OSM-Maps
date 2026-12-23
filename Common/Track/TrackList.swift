/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CoreLocation
import CloudKit

/// The saved tracks (iOS), stored as a whole with ``StatusManager``.
///
/// Tracks are added by recording, GPX import, and transfer from the Watch.
/// The list is saved when the app goes to the background and after some
/// changes. Preview images are stored separately (see ``Track/previewURL``).
@Observable class TrackList : Codable{

    /// The key under which the list is saved by ``StatusManager``.
    static var storeKey = "tracks"

    /// The app-wide track list.
    static var shared = TrackList()

    /// Replaces ``shared`` with the saved list, or an empty list. Called at app start.
    static func load(){
        if let data: TrackList = StatusManager.shared.getCodable(key: storeKey){
            print("got \(data.tracks.count) local tracks")
            shared = data
        }
        else{
            shared = TrackList()
        }
    }
    
    /// Saves all tracks with ``StatusManager``. Errors are only logged.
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
    
    /// All saved tracks.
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
    
    /// Removes all tracks and preview images and saves the empty list.
    func deleteAllData(){
        tracks.removeAll()
        FileManager.default.deleteAllFiles(dirURL: BasePaths.previewDirURL)
        save()
    }
    
    /// Removes a track and deletes its preview image.
    /// The list is not saved; call ``save()`` if needed.
    func deleteTrack(_ track: Track){
        track.prepareToDelete()
        tracks.remove(obj: track)
    }
    
}
