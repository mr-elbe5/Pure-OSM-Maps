/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CoreLocation

@Observable class TrackStatus: NSObject{
    
    static var shared = TrackStatus()
    
    var track: Track? = nil
    var recording: Bool = false
    var pausing = false
    var durationString: String = ""
    var coveredDistance: Int = 0
    var coveredAltitude: Int = 0
    var trackpointCount: Int = 0
    
    private var lastCoordinate = CLLocationCoordinate2D()
    private var lastAltitude: Double = 0.0
    private var uphill = 0.0
    private var downhill = 0.0
    
    override init(){
        super.init()
    }
    
    func toggleRecording(){
        recording = !recording
    }
    
    func pauseRecording(){
        recording = true
        pausing = true
    }
    
    func cancelTracking(){
        track = nil
        reset()
    }
    
    func stopRecording(){
        recording = false
        pausing = false
    }
    
    func resumeRecording(){
        recording = true
        pausing = false
    }
    
    func reset(){
        recording = false
        pausing = false
        durationString = ""
        coveredDistance = 0
        coveredAltitude = 0
        trackpointCount = 0
    }
    
    func startRecording(){
        track = Track()
        recording = true
    }
    
    func locationChanged(to location: CLLocation){
        if let trackpoint = addTrackpoint(from: location){
            VisibleTrack.shared.addTrackpoint(trackpoint)
        }
    }
    
    func addTrackpoint(from location: CLLocation) -> Trackpoint?{
        if let track = track{
            let tp = Trackpoint(location: location)
            if track.trackpoints.isEmpty{
                track.addTrackpoint(tp)
                lastCoordinate = location.coordinate
                lastAltitude = location.altitude
                uphill = 0
                downhill = 0
                print("starting track at \(tp.coordinate.debugString)")
                track.upDistance = 0
                return tp
            }
            let previousTrackpoint = track.trackpoints.last!
            // check time interval
            if let prevTimestamp = previousTrackpoint.timestamp, let timestamp = tp.timestamp{
                let timeDiff = prevTimestamp.distance(to: timestamp)
                //print("timeDiff = \(timeDiff)")
                if timeDiff < Settings.shared.trackpointInterval.interval{
                    //print("skipping by time")
                    return nil
                }
            }
            // check distance
            let horizontalDiff = lastCoordinate.distance(to: tp.coordinate)
            //print("horizontalDiff = \(horizontalDiff)")
            //print("horizontalAccuracy = \(location.horizontalAccuracy)")
            if Settings.shared.distanceFilter == .gps{
                if location.horizontalAccuracy >= 0, horizontalDiff < location.horizontalAccuracy{
                    //print("skipping location (missing accuracy)")
                    return nil
                }
            }
            else{
                if location.horizontalAccuracy >= 0, horizontalDiff < Settings.shared.distanceFilter.distance{
                    //print("skipping location (missing accuracy)")
                    return nil
                }
            }
            lastCoordinate = location.coordinate
            //print("adding trackpoint at \(tp.coordinate.debugString)")
            track.addTrackpoint(tp)
            track.distance += horizontalDiff
            //checking uphill
            if let tpAlt = tp.altitude{
                let verticalDiff = tpAlt - lastAltitude
                //print("verticalDiff = \(verticalDiff)")
                //print("verticalAccuracy = \(location.verticalAccuracy)")
                if location.verticalAccuracy >= 0, verticalDiff >= location.verticalAccuracy{
                    if verticalDiff > 0{
                        uphill += verticalDiff
                    }
                    else{
                        downhill += abs(verticalDiff)
                    }
                    lastAltitude = tpAlt
                }
                else{
                    //print("skipping altitude (missing accuracy)")
                }
            }
            durationString = track.durationString
            coveredDistance = Int(track.distance)
            coveredAltitude = Int(track.upDistance)
            trackpointCount = track.trackpoints.count
            return tp
        }
        return nil
    }
    
}

extension TrackStatus{
    
#if os(watchOS)
    
    func saveTrack(result: @escaping (Bool) -> Void){
        stopRecording()
        if let track = track{
            let encoder = JSONEncoder()
            encoder.outputFormatting = .prettyPrinted
            encoder.dateEncodingStrategy = .iso8601
            if let data = try? encoder.encode(track){
                if let json = String(data:data, encoding: .utf8){
                    PhoneConnector.shared.saveTrack(json: json){ success in
                        result(success)
                    }
                }
                else{
                    result(false)
                }
            }
            else{
                result(false)
            }
        }
        else{
            result(false)
        }
    }
    
#else
    
    func saveTrack(result: @escaping (Bool) -> Void){
        stopRecording()
        if let track = track{
            TrackList.shared.tracks.append(track)
            track.assertPreview()
            result(true)
        }
    }
    
#endif
    
}

