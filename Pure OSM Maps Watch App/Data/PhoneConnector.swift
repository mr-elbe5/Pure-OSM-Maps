/*
 Pure OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import WatchKit
import WatchConnectivity

/// The Watch side of the phone ↔ Watch connection (WatchConnectivity).
///
/// The phone counterpart is `WatchConnector`, which also documents the
/// message protocol.
///
/// Delegate methods are called on a background queue.
@Observable class PhoneConnector: NSObject {

    /// The result of the last ``requestConnection()``.
    enum ConnectionState: String {
        case connectionNotTested
        case connectionEstablished
        case connectionFailed
    }

    /// The app-wide connector.
    static var shared = PhoneConnector()

    /// The result of the last connection test, shown in the settings.
    var connectionState: ConnectionState = .connectionNotTested

    /// The session, or `nil` if WatchConnectivity is not supported.
    var session: WCSession?

    /// Sets up and activates the session if supported.
    override init() {
        if WCSession.isSupported() {
            session = WCSession.default
            super.init()
            session?.delegate = self
            session?.activate()
        }
        else{
            session = nil
            super.init()
        }
    }
    
    /// Tests the connection to the phone (`connection`) and updates
    /// ``connectionState``.
    ///
    /// - Note: On error, ``connectionState`` is set on a background queue,
    ///   although it is observed by views. Without a session nothing happens.
    func requestConnection() {
        //print("sending connection request")
        let request = ["request": "connection"]
        session?.sendMessage(
            request,
            replyHandler: { response in
                //print("Received response \(response)")
                DispatchQueue.main.async {
                    let result = response["connected"] as? Bool ?? false
                    self.connectionState = result ? .connectionEstablished : .connectionFailed
                }
            },
            errorHandler: { error in
                print("Error sending message:", error)
                self.connectionState = .connectionFailed
            }
        )
    }
    
    /// Sends a recorded track to the phone (`saveTrack`), which adds it to
    /// its track list.
    ///
    /// - Parameters:
    ///   - json: The track as JSON with ISO 8601 dates.
    ///   - completion: Called with `true` if the phone saved the track. On
    ///     success it runs on the main queue, on a send error on a background
    ///     queue. Never called if there is no session.
    func saveTrack(json: String, completion: @escaping (Bool) -> Void) {
        //print("watch saving track")
        let request = ["request": "saveTrack", "json": json] as [String : Any]
        session?.sendMessage(
            request,
            replyHandler: { response in
                DispatchQueue.main.async {
                    if let success = response["success"] as? Bool {
                        if success {
                            //print("track saved on phone")
                            completion(true)
                        }
                        else{
                            print("track not saved on phone")
                            completion(false)
                        }
                    }
                    else{
                        completion(false)
                    }
                }
            },
            errorHandler: { error in
                print("Error sending message:", error)
                completion(false)
            }
        )
    }
    
    /// Asks the phone to prepare a tile preload for the Watch (`preparePreload`).
    func preloadTiles(completion: @escaping (Bool) -> Void) {
        //print("watch saving track")
        let request = ["request": "preparePreload"] as [String : Any]
        session?.sendMessage(
            request,
            replyHandler: { response in
                
            },
            errorHandler: { error in
                print("Error sending message:", error)
                completion(false)
            }
        )
    }
}

extension PhoneConnector: WCSessionDelegate {
    /// Logs the activation result.
    func session(_: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        print("activationDidCompleteWith activationState:\(activationState.rawValue), error: \(String(describing: error))")
    }

    /// Handles requests from the phone (see the protocol table on `WatchConnector`):
    /// - `connection`: replies `connected: true`.
    /// - `tileUpload`: saves the tile image into the cache of the current
    ///   base map, replacing an existing file.
    /// - `trackUpload`: sets the track as ``PreparedRoute``, drawn below the
    ///   recorded track.
    /// - `tileSourcesUpload`: replaces both source lists, switches to the
    ///   default base map if the current one is gone, and redraws the map.
    /// - `prepareTileUpload`: selects the given base map, marks which tiles
    ///   of the block are already cached, and returns the block so the phone
    ///   can send only the missing tiles.
    ///
    /// - Note: This runs on a background queue, so `Settings`, `MapStatus`
    ///   and the source lists are changed off the main thread. The new source
    ///   lists are not saved here. Unknown requests get no reply, so the
    ///   sender only gets an error after a timeout.
    func session(_: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {
        //print("didReceiveMessage: \(message["request"] as? String ?? "")")
        if let request = message["request"] as? String {
            switch request {
            case "connection":
                print("got connection request")
                replyHandler(["connected": true as Any])
            case "tileUpload":
                let zoom = message["zoom"] as? Int ?? 0
                let x = message["x"] as? Int ?? 0
                let y = message["y"] as? Int ?? 0
                if let data = message["data"] as? Data{
                    var tile = MapTile(zoom: zoom, x: x, y: y, tileSource: MapSources.shared.tileSource)
                    tile.imageData = data
                    if FileManager.default.fileExists(atPath: tile.fileUrl.path()){
                        FileManager.default.deleteFile(url: tile.fileUrl)
                    }
                    if FileManager.default.saveFile(data: data, url: tile.fileUrl){
                        //print("file \(tile.fileUrl.lastPathComponent) received from phone")
                        replyHandler(["success": true])
                    }
                    else{
                        print("could not save file \(tile.fileUrl.lastPathComponent)")
                        replyHandler(["success": false])
                    }
                }
                else{
                    replyHandler(["success": false])
                }
            case "trackUpload":
                if let json = message["json"] as? String, let track:Track = Track.fromJSON(encoded: json){
                    // the route is observed by the map, so change it on the main queue
                    DispatchQueue.main.async {
                        PreparedRoute.shared.setTrack(track)
                    }
                    replyHandler(["success": true])
                }
                else{
                    replyHandler(["success": false])
                }
            case "tileSourcesUpload":
                if let mapJson = message["mapJson"] as? String, let mapSources:MapSources = MapSources.fromJSON(encoded: mapJson){
                    // Keep the Watch's own base map selection if it is still available
                    let selectedName = MapSources.shared.tileSource.name
                    if let source = mapSources.tileSources.getByName(selectedName){
                        mapSources.tileSource = source
                    }
                    // Update in place, so views holding the shared instance stay current
                    MapSources.shared.update(from: mapSources)
                    MapSources.shared.save()
                    MapStatus.shared.updateTiles()
                    replyHandler(["success": true])
                }
                else{
                    replyHandler(["success": false])
                }
            case "prepareTileUpload":
                if let tileSourceName = message["tileSource"] as? String,
                   let tileSource = MapSources.shared.tileSources.getByName(tileSourceName),
                   let data = message["data"] as? Data,
                   let tiles = try? JSONDecoder().decode(TileDataBlock.self, from: data){
                    MapSources.shared.tileSource = tileSource
                    let existingTiles = tiles.checkExistingTiles(tileSource: tileSource)
                    print("preparing upload: found \(existingTiles) existing tiles")
                    if let response = try? JSONEncoder().encode(tiles){
                        replyHandler(["success": true, "data" : response as Any])
                    }
                    else{
                        replyHandler(["success": false])
                    }
                }
                else{
                    replyHandler(["success": false])
                }
            default:
                break
            }
        }
        
    }
}

