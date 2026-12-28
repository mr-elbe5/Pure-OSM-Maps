/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CoreLocation

/// The state of track recording, and the filter that decides which locations
/// become trackpoints.
///
/// ## Lifecycle
/// 1. ``startRecording()`` sets ``recording`` and makes the map follow the
///    current location.
/// 2. While recording, ``LocationStatus`` passes each location update to
///    ``locationChanged(to:)``, which adds a trackpoint if it passes the
///    filters (see ``addTrackpoint(from:)``).
/// 3. ``stopRecording()`` ends recording; the trackpoints are kept.
/// 4. ``saveTrack(result:)`` stores them as a ``Track``: in ``TrackList`` on
///    iOS, or sends it to the phone on watchOS. ``cancelRecording()`` and
///    ``reset()`` discard them.
///
/// While ``recording`` is `true`, the app keeps location updates running in the
/// background (see `MobileApp`).
///
/// The observed values (``durationString``, ``coveredDistance``, …) change
/// with each added trackpoint, for display in the UI. ``MapTopLayer`` draws
/// the recorded ``trackpoints`` as an orange line.
@Observable class TrackRecorder: NSObject{

    /// The app-wide recording state.
    static var shared = TrackRecorder()

    /// The recorded points, in order.
    var trackpoints:[Trackpoint] = []
    /// Whether recording is active.
    var recording: Bool = false
    /// The track distance in whole meters.
    var coveredDistance: Int = 0
    /// The track's total climb in whole meters, filtered like ``uphill``.
    var coveredAltitude: Int = 0
    /// The number of trackpoints.
    var trackpointCount: Int = 0
    
    /// The coordinate of the last added trackpoint, for the distance filter.
    private var lastCoordinate = CLLocationCoordinate2D()
    /// The altitude of the last accepted altitude change.
    private var lastAltitude: Double = 0.0
    /// Climb in meters, counting only changes larger than the vertical accuracy.
    private var uphill = 0.0
    /// Descent in meters, filtered like ``uphill``. Currently not used.
    private var downhill = 0.0
    /// The timestamp of the first trackpoint, or now if there is none.
    var startTime : Date{
        trackpoints.first?.timestamp ?? Date()
    }
    /// The timestamp of the last trackpoint, or now if there is none.
    var endTime :Date{
        trackpoints.last?.timestamp ?? Date()
    }
    /// The time from the first to the last trackpoint.
    private var duration : TimeInterval{
        startTime.distance(to: endTime)
    }
    /// The recorded duration formatted with ``Track/durationFormatter``.
    var durationString: String{
        Track.durationFormatter.string(from: duration) ?? "00:00"
    }
    
    override init(){
        super.init()
    }
    
    /// Starts recording and turns on following the current location.
    ///
    /// When a new track begins (no trackpoints yet), the track shown on the
    /// map is removed, so the new track is not drawn as a continuation of it.
    func startRecording(){
        if trackpoints.isEmpty{
            VisibleTrack.shared.reset()
        }
        recording = true
        Settings.shared.followLocation = true
    }
    
    /// Ends recording. The trackpoints are kept until they are saved or discarded.
    func stopRecording(){
        recording = false
    }

    /// Discards the recorded trackpoints and resets the state.
    func cancelRecording(){
        reset()
    }

    /// Removes the trackpoints, ends recording and resets the displayed values.
    func reset(){
        trackpoints.removeAll()
        recording = false
        coveredDistance = 0
        coveredAltitude = 0
        trackpointCount = 0
        lastCoordinate = CLLocationCoordinate2D()
        lastAltitude = 0
        uphill = 0
        downhill = 0
    }
    
    /// Handles a new location while recording: adds it as a trackpoint if it
    /// passes the filters, and shows it on the map through ``VisibleTrack``.
    func locationChanged(to location: CLLocation){
        if let trackpoint = addTrackpoint(from: location){
            VisibleTrack.shared.addTrackpoint(trackpoint)
        }
    }
    
    /// Adds a location as trackpoint if it passes the filters.
    ///
    /// The first location is always added. A later one is skipped if
    /// - it is less than `Settings.shared.trackpointInterval` after the
    ///   previous trackpoint, or
    /// - it is closer to the previous trackpoint than the horizontal accuracy
    ///   (distance filter `.gps`) or than `Settings.shared.distanceFilter`.
    ///
    /// For an added point, the distance is added to ``coveredDistance``. An
    /// altitude change (up or down) counts towards climb or descent only if
    /// its amount is at least the vertical accuracy; smaller changes add up
    /// until they pass that limit.
    ///
    /// - Returns: The new trackpoint, or `nil` if the location was skipped.
    func addTrackpoint(from location: CLLocation) -> Trackpoint?{
        let tp = Trackpoint(location: location)
        if trackpoints.isEmpty{
            trackpoints.append(tp)
            lastCoordinate = location.coordinate
            lastAltitude = location.altitude
            print("starting track at \(tp.coordinate.debugString)")
            coveredDistance = 0
            coveredAltitude = 0
            return tp
        }
        let previousTrackpoint = trackpoints.last!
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
                print("skipping location (missing accuracy)")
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
        print("adding trackpoint after \(horizontalDiff)m")
        trackpoints.append(tp)
        coveredDistance += Int(horizontalDiff)
        //checking uphill and downhill
        if let tpAlt = tp.altitude{
            let verticalDiff = tpAlt - lastAltitude
            //print("verticalDiff = \(verticalDiff)")
            //print("verticalAccuracy = \(location.verticalAccuracy)")
            // compare the amount, so descents are counted and update lastAltitude too
            if location.verticalAccuracy >= 0, abs(verticalDiff) >= location.verticalAccuracy{
                if verticalDiff >= 0{
                    uphill += verticalDiff
                }
                else{
                    downhill += abs(verticalDiff)
                }
                lastAltitude = tpAlt
                coveredAltitude = Int(uphill)
            }
            else{
                //print("skipping altitude (missing accuracy)")
            }
        }
        trackpointCount = trackpoints.count
        return tp
    }
}

extension TrackRecorder{
    
#if os(watchOS)

    /// Stops recording, creates a ``Track`` from the trackpoints and sends it
    /// as JSON to the phone through `PhoneConnector`, where it is added to the
    /// phone's track list. The trackpoints are kept; the caller resets them.
    ///
    /// - Parameter result: Called with `true` if the phone confirmed the
    ///   save, otherwise `false`.
    func saveTrack(result: @escaping (Bool) -> Void){
        stopRecording()
        if !trackpoints.isEmpty{
            let track = Track()
            track.trackpoints.append(contentsOf: trackpoints)
            track.updateFromTrackpoints()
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

    /// Stops recording, creates a ``Track`` from the trackpoints (named by its
    /// start date), adds it to ``TrackList``, saves the list and creates the
    /// preview. The trackpoints are kept; the caller resets them, like on watchOS.
    ///
    /// - Parameter result: Called with `true` when the track was added, or
    ///   `false` if there are no trackpoints.
    func saveTrack(result: @escaping (Bool) -> Void){
        stopRecording()
        if !trackpoints.isEmpty{
            let track = Track()
            track.setTrackpoints(trackpoints)
            TrackList.shared.tracks.append(track)
            TrackList.shared.save()
            track.assertPreview()
            result(true)
        }
        else{
            result(false)
        }
    }
    
#endif
    
}

