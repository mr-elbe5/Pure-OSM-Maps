/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import WatchConnectivity

class WatchConnector: NSObject {
    
    static var shared = WatchConnector()
    
    var session = WCSession.default

    override init() {
        super.init()
        session.delegate = self
    }
    
    func start(){
        session.activate()
    }
    
    var isWatchConnected: Bool {
        session.isWatchAppInstalled && session.isPaired && session.activationState == .activated
    }
    
    func sendTrack(_ track: Track, completion: @escaping (Bool) -> Void) {
        print("sending track")
        if !isWatchConnected {
            print("not connected to phone")
            completion(false)
            return
        }
        let json = track.toJSON()
        session.sendMessage([
            "request": "trackUpload",
            "json": json as Any
        ], replyHandler: {response in
            DispatchQueue.main.async {
                if let success = response["success"] as? Bool {
                    completion(success)
                }
                else{
                    completion(false)
                }
            }
        }) { error in
            print("error sending route: \(error)")
        }
    }
    
    func sendTileSources(completion: @escaping (Bool) -> Void){
        print("sending tile sources")
        if !isWatchConnected {
            print("not connected to phone")
            completion(false)
            return
        }
        let tileJson = TileSources.shared.toJSON()
        let overlayJson = OverlayTileSources.shared.toJSON()
        session.sendMessage([
            "request": "tileSourcesUpload",
            "tileJson": tileJson as Any,
            "overlayJson": overlayJson as Any
        ], replyHandler: {response in
            DispatchQueue.main.async {
                if let success = response["success"] as? Bool {
                    completion(success)
                }
                else{
                    completion(false)
                }
            }
        }) { error in
            print("error sending tileSources: \(error)")
        }
    }
    
}

extension WatchConnector: WCSessionDelegate {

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

    func sessionDidDeactivate(_ session: WCSession) {
        print("sessionDidDeactivate: \(session)")
    }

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
            default:
                break
            }
        }
        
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

