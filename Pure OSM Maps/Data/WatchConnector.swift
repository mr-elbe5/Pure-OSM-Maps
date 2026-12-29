/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import WatchConnectivity

/// The phone side of the phone ↔ Watch connection (WatchConnectivity).
///
/// The Watch counterpart is `PhoneConnector`.
///
/// ## Message protocol
/// All messages are dictionaries sent with `sendMessage(_:replyHandler:)`.
/// The `"request"` key names the message; the reply is a dictionary.
///
/// | Request | Direction | Payload | Reply |
/// |---|---|---|---|
/// | `connection` | either | – | `connected: Bool` |
/// | `saveTrack` | Watch → phone | `json`: `Track` as JSON | `success: Bool` |
/// | `requestTileSources` | Watch → phone | – | `success: Bool`, `mapJson`: `MapSources` as JSON |
/// | `requestPreparedRoute` | Watch → phone | – | `success: Bool`, `json`: `PreparedRoute` as JSON; `success: false` and no `json` if the phone has no route |
/// | `prepareTileUpload` | phone → Watch | `tileSource`: name, `data`: `TileDataBlock` as JSON | `success: Bool`, `data`: the block with `present` flags set |
/// | `tileUpload` | phone → Watch | `zoom`, `x`, `y`: Int, `data`: PNG | `success: Bool` |
/// | `preparePreload` | Watch → phone | – | – |
///
/// JSON dates use ISO 8601.
///
/// `sendMessage` works only while the other app is reachable. A message from
/// the Watch can wake the phone app in the background, but not the other way
/// round, so data the Watch needs (tile sources, prepared route) is requested
/// by the Watch and returned in the reply. Delegate methods are called on a
/// background queue.
class WatchConnector: NSObject {

    /// The app-wide connector.
    static var shared = WatchConnector()

    /// The default WatchConnectivity session.
    var session = WCSession.default

    /// Sets this object as the session delegate. Call ``start()`` to activate.
    override init() {
        super.init()
        session.delegate = self
    }

    /// Activates the session. Called at app start, so requests from the
    /// Watch are also handled when the app is woken in the background.
    func start(){
        session.activate()
    }

    /// Whether a paired Watch has the app installed and the session is active.
    ///
    /// This does not check `session.isReachable`, which `sendMessage` also
    /// requires.
    var isWatchConnected: Bool {
        session.isWatchAppInstalled && session.isPaired && session.activationState == .activated
    }

}

extension WatchConnector: WCSessionDelegate {

    /// Logs the activation result.
    func session(_ session: WCSession, activationDidCompleteWith activationState: WCSessionActivationState, error: Error?) {
        if let error = error{
            print("Watch session failed with:\(String(describing: error))")
            return
        }
        print("Watch session is paired: \(session.isPaired)")
        print("Watch session is activated: \(session.activationState == .activated)")
    }
    
    func sessionReachabilityDidChange(_ session: WCSession) {
        print("Watch session reachability is: \(session.isReachable)")
    }

    func sessionDidBecomeInactive(_ session: WCSession) {
        print("sessionDidBecomeInactive: \(session)")
    }

    /// Called when the user switches to another Watch.
    ///
    /// - Note: Apple recommends calling `session.activate()` here so the
    ///   session works with the new Watch; currently it is only logged.
    func sessionDidDeactivate(_ session: WCSession) {
        print("sessionDidDeactivate: \(session)")
    }

    /// Handles requests from the Watch (see the protocol table on
    /// ``WatchConnector``):
    /// - `connection`: replies `connected: true`.
    /// - `saveTrack`: decodes the track, recomputes its values, names it by
    ///   its start date, adds it to ``TrackList`` and saves the list. Tracks
    ///   without points are rejected.
    /// - `requestTileSources`: replies with ``MapSources`` as JSON.
    /// - `requestPreparedRoute`: replies with the ``PreparedRoute`` as compact
    ///   JSON, or `success: false` if there is no route.
    ///
    /// - Note: This runs on a background queue, so `TrackList.shared` (which
    ///   is observed by views) is changed off the main thread. Unknown
    ///   requests get no reply, so the sender only gets an error after a
    ///   timeout.
    func session(_: WCSession, didReceiveMessage message: [String: Any], replyHandler: @escaping ([String: Any]) -> Void) {
        //print("didReceiveMessage: \(message)")
        if let request = message["request"] as? String {
            switch request {
            case "connection":
                //print("got connection request")
                replyHandler(["connected": true as Any])
            case "saveTrack":
                print("receiving track from watch")
                if let json = message["json"] as? String, let track = createTrack(json: json){
                    TrackList.shared.tracks.append(track)
                    TrackList.shared.save()
                    //print("saved track on phone")
                    replyHandler(["success": true as Any])
                }
                else{
                    replyHandler(["success": false as Any])
                }
            case "requestTileSources":
                print("sending tile sources to watch")
                // shared state is observed by views, so read it on the main queue
                DispatchQueue.main.async {
                    replyHandler(["success": true, "mapJson": MapSources.shared.toJSON()])
                }
            case "requestPreparedRoute":
                print("sending prepared route to watch")
                DispatchQueue.main.async {
                    let route = PreparedRoute.shared
                    if !route.isEmpty, let json = route.toTransferJSON(){
                        replyHandler(["success": true, "json": json])
                    }
                    else{
                        replyHandler(["success": false])
                    }
                }
            default:
                break
            }
        }
        
        /// Decodes a track from the Watch, or returns `nil` if it can't be
        /// decoded or has no points.
        func createTrack(json: String) -> Track?{
            if let data =  json.data(using: .utf8){
                let decoder = JSONDecoder()
                decoder.dateDecodingStrategy = .iso8601
                do{
                    let track: Track = try decoder.decode(Track.self, from : data)
                    if track.trackpoints.isEmpty{
                        return nil
                    }
                    track.updateFromTrackpoints()
                    track.setNameByDate()
                    return track
                }
                catch (let err){
                    print(err.localizedDescription)
                }
            }
            return nil
        }
    }
        
}

