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

    /// The result of the last data request from the phone.
    enum RequestState: String {
        case notRequested
        case succeeded
        /// The phone answered, but had nothing to send (no prepared route).
        case empty
        case failed
    }

    /// The app-wide connector.
    static var shared = PhoneConnector()

    /// The result of the last connection test, shown in the settings.
    var connectionState: ConnectionState = .connectionNotTested
    /// The result of the last ``requestTileSources()``, shown in the settings.
    var tileSourcesState: RequestState = .notRequested
    /// The result of the last ``requestPreparedRoute()``, shown in the settings.
    var preparedRouteState: RequestState = .notRequested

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
    /// ``connectionState``. Without a session nothing happens.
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
                DispatchQueue.main.async {
                    self.connectionState = .connectionFailed
                }
            }
        )
    }
    
    /// Requests the phone's tile sources (`requestTileSources`) and replaces
    /// the Watch's lists with them. The Watch keeps its selected base map if
    /// the phone also has it. Updates ``tileSourcesState``.
    func requestTileSources() {
        guard let session else {
            tileSourcesState = .failed
            return
        }
        session.sendMessage(
            ["request": "requestTileSources"],
            replyHandler: { response in
                DispatchQueue.main.async {
                    if response["success"] as? Bool == true,
                       let mapJson = response["mapJson"] as? String,
                       let mapSources: MapSources = MapSources.fromJSON(encoded: mapJson){
                        // Keep the Watch's own base map selection if it is still available
                        let selectedName = MapSources.shared.tileSource.name
                        if let source = mapSources.tileSources.getByName(selectedName){
                            mapSources.tileSource = source
                        }
                        // Update in place, so views holding the shared instance stay current
                        MapSources.shared.update(from: mapSources)
                        MapSources.shared.save()
                        MapStatus.shared.updateTiles()
                        self.tileSourcesState = .succeeded
                    }
                    else{
                        self.tileSourcesState = .failed
                    }
                }
            },
            errorHandler: { error in
                print("Error requesting tile sources:", error)
                DispatchQueue.main.async {
                    self.tileSourcesState = .failed
                }
            }
        )
    }
    
    /// Requests the phone's prepared route (`requestPreparedRoute`), uses it
    /// as the Watch's ``PreparedRoute``, saves it, and moves and zooms the map
    /// to it (turning off following the location). If the phone has no
    /// route, the Watch's route is kept. Updates ``preparedRouteState``.
    func requestPreparedRoute() {
        guard let session else {
            preparedRouteState = .failed
            return
        }
        session.sendMessage(
            ["request": "requestPreparedRoute"],
            replyHandler: { response in
                DispatchQueue.main.async {
                    if response["success"] as? Bool == true,
                       let json = response["json"] as? String,
                       let route: PreparedRoute = PreparedRoute.fromJSON(encoded: json),
                       !route.isEmpty{
                        PreparedRoute.shared.update(from: route)
                        PreparedRoute.shared.save()
                        // stop following, or the next location update moves the map back
                        Settings.shared.followLocation = false
                        PreparedRoute.shared.moveMapToRoute()
                        self.preparedRouteState = .succeeded
                    }
                    else if response["success"] as? Bool == false{
                        self.preparedRouteState = .empty
                    }
                    else{
                        self.preparedRouteState = .failed
                    }
                }
            },
            errorHandler: { error in
                print("Error requesting prepared route:", error)
                DispatchQueue.main.async {
                    self.preparedRouteState = .failed
                }
            }
        )
    }
    
    /// Removes the prepared route from the Watch and saves the empty route.
    func removePreparedRoute() {
        PreparedRoute.shared.reset()
        PreparedRoute.shared.save()
        preparedRouteState = .notRequested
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
    /// - `prepareTileUpload`: selects the given base map, marks which tiles
    ///   of the block are already cached, and returns the block so the phone
    ///   can send only the missing tiles.
    ///
    /// Tile sources and the prepared route are not pushed by the phone, but
    /// requested by the Watch (``requestTileSources()``,
    /// ``requestPreparedRoute()``).
    ///
    /// - Note: This runs on a background queue, so the selected base map is
    ///   changed off the main thread. Unknown requests get no reply, so the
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

