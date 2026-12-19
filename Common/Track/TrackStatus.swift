/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CoreLocation

/// The state of track recording, and the filter that decides which locations
/// become trackpoints.
///
/// ## Lifecycle
/// 1. ``startRecording()`` creates a new ``track``.
/// 2. Each location update goes to ``locationChanged(to:)``, which adds a
///    trackpoint if it passes the filters (see ``addTrackpoint(from:)``).
/// 3. ``stopRecording()`` ends recording; the track is kept.
/// 4. ``saveTrack(result:)`` stores it: in ``TrackList`` on iOS, or sends it to
///    the phone on watchOS. ``cancelTracking()`` discards it.
///
/// While ``recording`` is `true`, the app keeps location updates running in the
/// background (see `MobileApp`).
///
/// The published values (``durationString``, ``coveredDistance``, …) are
/// updated with each added trackpoint, for display in the UI.
@Observable class TrackStatus: NSObject{

    /// The app-wide recording state.
    static var shared = TrackStatus()

    /// The track being recorded or not yet saved, or `nil`.
    var track: Track? = nil
    /// Whether recording is active (also `true` while paused).
    var recording: Bool = false
    /// Whether recording is paused.
    var pausing = false
    /// The track duration, formatted for display.
    var durationString: String = ""
    /// The track distance in whole meters.
    var coveredDistance: Int = 0
    /// The track's total climb in whole meters.
    var coveredAltitude: Int = 0
    /// The number of trackpoints.
    var trackpointCount: Int = 0

    /// The coordinate of the last added trackpoint, for the distance filter.
    private var lastCoordinate = CLLocationCoordinate2D()
    /// The altitude of the last accepted altitude change.
    private var lastAltitude: Double = 0.0
    /// Climb in meters, counting only changes larger than the vertical accuracy.
    /// - Note: Computed but currently not used; the UI shows the track's
    ///   unfiltered `upDistance`.
    private var uphill = 0.0
    /// Descent in meters, filtered like ``uphill``. Currently not used.
    private var downhill = 0.0

    override init(){
        super.init()
    }

    /// Flips ``recording`` without creating or ending a track.
    /// - Note: Currently not used.
    func toggleRecording(){
        recording = !recording
    }

    /// Marks recording as paused.
    func pauseRecording(){
        recording = true
        pausing = true
    }

    /// Discards the current track and resets the state.
    func cancelTracking(){
        track = nil
        reset()
    }

    /// Ends recording. The track is kept until it is saved or cancelled.
    func stopRecording(){
        recording = false
        pausing = false
    }

    /// Continues a paused recording.
    func resumeRecording(){
        recording = true
        pausing = false
    }

    /// Resets the flags and displayed values. The ``track`` is kept.
    func reset(){
        recording = false
        pausing = false
        durationString = ""
        coveredDistance = 0
        coveredAltitude = 0
        trackpointCount = 0
    }
    
    /// Starts recording a new, empty track. An unsaved previous track is replaced.
    func startRecording(){
        track = Track()
        recording = true
    }

    /// Handles a new location while recording: adds it as a trackpoint if it
    /// passes the filters, and shows it on the map through ``VisibleTrack``.
    func locationChanged(to location: CLLocation){
        if let trackpoint = addTrackpoint(from: location){
            VisibleTrack.shared.addTrackpoint(trackpoint)
        }
    }
    
    /// Adds a location to the track if it passes the filters.
    ///
    /// The first location is always added. Later locations are skipped if:
    /// - **Time:** less than `Settings.shared.trackpointInterval` has passed
    ///   since the previous trackpoint.
    /// - **Distance:** they are closer to the previous trackpoint than the
    ///   distance filter. With the `.gps` setting the filter is the location's
    ///   horizontal accuracy, otherwise the fixed distance from
    ///   `Settings.shared.distanceFilter`. Locations with invalid accuracy
    ///   (negative) are not filtered by distance.
    ///
    /// - Note: `Track.addTrackpoint(_:)` already recomputes the distance over
    ///   all points. Adding `horizontalDiff` afterwards counts the latest
    ///   segment twice, so ``coveredDistance`` is a bit too high.
    ///
    /// - Note: The altitude filter (`verticalDiff >= verticalAccuracy`) never
    ///   accepts a descent, because a negative difference is always smaller
    ///   than the accuracy.
    ///
    /// - Parameter location: The new location.
    /// - Returns: The added trackpoint, or `nil` if the location was skipped or
    ///   there is no track.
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

    /// Stops recording and sends the track as JSON to the phone through
    /// `PhoneConnector`, where it is added to the phone's track list.
    ///
    /// - Parameter result: Called with `true` if the phone confirmed the
    ///   save, otherwise `false`.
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

    /// Stops recording, adds the track to ``TrackList`` and creates its preview.
    ///
    /// - Note: The list itself is not saved here; it is saved when the app goes
    ///   to the background. If there is no track, `result` is never called.
    ///
    /// - Parameter result: Called with `true` when the track was added.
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

