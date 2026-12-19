/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation
import CloudKit

/// A recorded or imported track: an ordered list of trackpoints with summary
/// values (distance, climb and descent, bounding region).
///
/// Tracks are recorded through ``TrackStatus``, received from the Watch, or
/// imported from GPX files with ``loadFromFile(gpxUrl:result:)``. Saved tracks
/// are kept in ``TrackList`` and stored as JSON.
///
/// ## Summary values
/// ``distance``, ``upDistance``, ``downDistance`` and ``coordinateRegion`` are
/// stored, not computed on the fly. Call ``updateFromTrackpoints()`` after
/// changing ``trackpoints`` directly. The `add…`/`insert…`/`set…` methods
/// do this for you.
///
/// ## Preview image
/// On iOS each track has a JPEG preview in ``BasePaths/previewDirURL``,
/// created by ``TrackImageCreator``. On watchOS the preview methods do nothing.
///
/// ## GPX import
/// `Track` is its own `XMLParserDelegate`. It reads `trkpt` elements with their
/// `ele` and `time` children, and appends the text of `name` elements to ``name``.
@Observable class Track: NSObject, Codable, Identifiable{

    /// Edge length in pixels of the square preview image.
    static var previewSize: CGFloat = 512

    /// Imports a track from a GPX file.
    ///
    /// Distances and region are computed after parsing. `result` is called only
    /// on success: if the file can't be read, isn't valid XML, or has no
    /// trackpoints, nothing is called.
    ///
    /// - Note: The new track starts with the name "Tour", and the GPX `name`
    ///   text is appended to it (e.g. "TourMy Hike"). If the file has several
    ///   `name` elements, all are appended.
    ///
    /// - Parameters:
    ///   - gpxUrl: The GPX file.
    ///   - result: Called synchronously with the imported track.
    static func loadFromFile(gpxUrl: URL, result: @escaping (Track) -> Void){
        if let data = FileManager.default.readFile(url: gpxUrl){
            let parser = XMLParser(data: data)
            let track = Track()
            parser.delegate = track
            guard parser.parse(), !track.trackpoints.isEmpty else { return }
            // compute distances and region from the parsed trackpoints
            track.updateFromTrackpoints()
            result(track)
        }
    }
    
    /// Formats durations as at most two units, e.g. "1 hr, 5 min".
    static var durationFormatter: DateComponentsFormatter = {
        let formatter = DateComponentsFormatter()
        formatter.allowedUnits = [.hour, .minute, .second]
        formatter.unitsStyle = .short
        formatter.maximumUnitCount = 2
        formatter.collapsesLargestUnit = false
        formatter.zeroFormattingBehavior = .default
        return formatter
    }()
    
    /// Two tracks are equal if they have the same ``id``.
    static func == (lhs: Track, rhs: Track) -> Bool {
        lhs.id == rhs.id
    }
        
    /// The saved keys. `startTime` and `endTime` are listed but not encoded;
    /// they are derived from the trackpoints.
    private enum CodingKeys: String, CodingKey {
        case id
        case creationDate
        case name
        case trackpoints
        case startTime
        case endTime
        case distance
        case upDistance
        case downDistance
        case coordinateRegion
        case centerCoordinateLatitude
        case centerCoordinateLongitude
    }
    
    /// Unique identifier, also used in the preview file name.
    var id: UUID
    /// When the track object was created (recording start or import time).
    /// Used for sorting.
    var creationDate: Date
    /// The name shown to the user.
    var name : String
    /// The points of the track in recording order.
    var trackpoints: TrackpointList
    /// When the current pause started, or `nil` if not paused. Not saved.
    var pauseTime : Date? = nil
    /// The total length of all finished pauses in seconds. Not saved.
    var pauseLength : TimeInterval = 0
    /// Horizontal length in meters.
    var distance : CGFloat
    /// Total climb in meters.
    var upDistance : CGFloat
    /// Total descent in meters.
    var downDistance : CGFloat
    /// The bounding region of all trackpoints.
    var coordinateRegion : CoordinateRegion? = nil
    /// The center of ``coordinateRegion``.
    var centerCoordinate : CLLocationCoordinate2D? = nil
    /// Whether the preview image file exists. Not saved.
    var previewExists: Bool = false

    /// GPX parsing state: the element currently being read.
    var currentTag: String? = nil
    /// GPX parsing state: the trackpoint currently being read.
    var currentPoint: Trackpoint? = nil

    /// The bounding region in world coordinates.
    var worldRect: CGRect?{
        coordinateRegion?.worldRect
    }

    /// The timestamp of the first trackpoint, or now if there is none.
    var startTime : Date{
        trackpoints.first?.timestamp ?? Date()
    }
    /// The timestamp of the last trackpoint, or now if there is none.
    var endTime :Date{
        trackpoints.last?.timestamp ?? Date()
    }

    /// ``duration`` formatted for display.
    var durationString: String{
        return Self.durationFormatter.string(from: duration) ?? "00:00"
    }

    /// The time from the first to the last trackpoint (or to the start of the
    /// current pause), minus pauses.
    var duration : TimeInterval{
        if let pauseTime = pauseTime{
            return startTime.distance(to: pauseTime) - pauseLength
        }
        return startTime.distance(to: endTime) - pauseLength
    }
    
    /// Like ``duration``, but up to now instead of the last trackpoint.
    /// Useful while recording.
    var durationUntilNow : TimeInterval{
        if let pauseTime = pauseTime{
            return startTime.distance(to: pauseTime) - pauseLength
        }
        return startTime.distance(to: Date.now) - pauseLength
    }
    
    /// The coordinate of the first trackpoint.
    var startCoordinate: CLLocationCoordinate2D?{
        trackpoints.first?.coordinate
    }

    /// The coordinate of the last trackpoint.
    var endCoordinate: CLLocationCoordinate2D?{
        trackpoints.last?.coordinate
    }

    /// The file name of the preview image.
    var fileName: String{
        "track_\(id).jpg"
    }

    /// The location of the preview image, in the caches directory.
    var previewURL: URL{
        BasePaths.previewDirURL.appendingPathComponent(fileName)
    }

    /// Creates an empty track named "Tour".
    override init(){
        id = UUID()
        creationDate = Date()
        name = "Tour"
        trackpoints = TrackpointList()
        distance = 0
        upDistance = 0
        downDistance = 0
        super.init()
    }
    
    /// Decodes a saved track. Missing values get defaults, a missing region is
    /// computed from the trackpoints, and on iOS a missing preview is created.
    ///
    /// The center coordinate is only restored if its latitude is not `0`.
    required init(from decoder: Decoder) throws {
        let values: KeyedDecodingContainer<CodingKeys> = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        creationDate = try values.decodeIfPresent(Date.self, forKey: .creationDate) ?? Date()
        name = try values.decodeIfPresent(String.self, forKey: .name) ?? ""
        trackpoints = try values.decodeIfPresent(MapPointList.self, forKey: .trackpoints) ?? MapPointList()
        distance = try values.decodeIfPresent(CGFloat.self, forKey: .distance) ?? 0
        upDistance = try values.decodeIfPresent(CGFloat.self, forKey: .upDistance) ?? 0
        downDistance = try values.decodeIfPresent(CGFloat.self, forKey: .downDistance) ?? 0
        coordinateRegion = try values.decodeIfPresent(CoordinateRegion.self, forKey: .coordinateRegion)
        if let lat = try values.decodeIfPresent(CLLocationDegrees.self, forKey: .centerCoordinateLatitude), lat != 0,
           let lon = try values.decodeIfPresent(CLLocationDegrees.self, forKey: .centerCoordinateLongitude){
            if lat != 0 || lon != 0{
                centerCoordinate = CLLocationCoordinate2D(latitude: lat, longitude: lon)
            }
        }
        super.init()
        if coordinateRegion == nil{
            updateCoordinateRegion()
        }
        assertPreview()
    }
    
    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(creationDate, forKey: .creationDate)
        try container.encode(name, forKey: .name)
        try container.encode(trackpoints, forKey: .trackpoints)
        try container.encode(distance, forKey: .distance)
        try container.encode(upDistance, forKey: .upDistance)
        try container.encode(downDistance, forKey: .downDistance)
        try container.encode(coordinateRegion, forKey: .coordinateRegion)
        try container.encodeIfPresent(centerCoordinate?.latitude, forKey: .centerCoordinateLatitude)
        try container.encodeIfPresent(centerCoordinate?.longitude, forKey: .centerCoordinateLongitude)
        
    }
    
    /// Replaces the trackpoints with those of another track and recomputes the
    /// summary values. Name and ID are kept.
    func update(from track: Track){
        trackpoints.removeAll()
        trackpoints.append(contentsOf: track.trackpoints)
        updateFromTrackpoints()
    }
    
    /// Sets a localized name containing the start date and time.
    func setNameByDate(){
        name = "tourOf".localize(s: startTime.dateTimeString)
    }

    /// Starts a pause. The time until ``resumeTracking()`` is not counted in
    /// ``duration``.
    func pauseTracking(){
        pauseTime = Date.now
    }

    /// Ends a pause and adds its length to ``pauseLength``.
    func resumeTracking(){
        if let pauseTime = pauseTime{
            pauseLength += pauseTime.distance(to: Date.now)
            self.pauseTime = nil
        }
    }
    
    /// Returns the index of the first trackpoint with the same coordinate, or `-1`.
    func trackpointIndex(of tp: Mappoint) -> Int {
        if let index = trackpoints.firstIndex(where: { $0 == tp }) {
            return index
        }
        return -1
    }
    
    /// Returns the index of the selected trackpoint if exactly one is selected,
    /// otherwise `nil`.
    func  getSingleSelectedTrackpointIndex() -> Int?{
        var idx: Int?
        for i in 0..<trackpoints.count{
            let tp = trackpoints[i]
            if tp.selected{
                if idx == nil {
                    idx = i
                }
                else{
                    idx = nil
                    break
                }
            }
        }
        return idx
    }
    
    /// Deselects all trackpoints and selects the one at `idx`.
    func  selectSingleTrackpoint(at idx: Int){
        trackpoints.deselectAll()
        trackpoints[idx].selected = true
    }
    
    /// Appends a trackpoint and recomputes the summary values.
    ///
    /// The summary is recomputed over all points, so adding *n* points one
    /// by one costs O(n²) in total.
    func addTrackpoint(_ tp: Trackpoint){
        trackpoints.append(tp)
        updateFromTrackpoints()
    }
    
    /// Inserts a trackpoint before `index` and recomputes the summary values.
    ///
    /// Does nothing if `index` is negative or not before the last point, so
    /// a point cannot be inserted before the last point or at the end.
    func insertTrackpoint(_ tp: Trackpoint, at index: Int){
        if index < 0 || index >= trackpoints.count - 1{
            return
        }
        trackpoints.insert(tp, at: index)
        updateFromTrackpoints()
    }
    
    /// Replaces all trackpoints and recomputes the summary values.
    /// An empty list is ignored.
    func setTrackpoints(_ trackpoints: TrackpointList){
        if !trackpoints.isEmpty{
            self.trackpoints = trackpoints
            updateFromTrackpoints()
        }
    }
    
    /// Recomputes ``distance``, ``upDistance``, ``downDistance`` and the region
    /// from the trackpoints.
    ///
    /// Climb and descent add up every altitude change between consecutive
    /// points that both have an altitude, without filtering out GPS noise.
    /// Nothing changes for an empty track.
    func updateFromTrackpoints(){
        if !trackpoints.isEmpty{
            distance = 0
            upDistance = 0
            downDistance = 0
            var last : Mappoint? = nil
            for tp in trackpoints{
                if let last = last{
                    distance += last.coordinate.distance(to: tp.coordinate)
                    if let tpAlt = tp.altitude, let lastAlt = last.altitude{
                        let verticalDiff = tpAlt - lastAlt
                        if verticalDiff > 0{
                            upDistance += verticalDiff
                        }
                        else{
                            downDistance += abs(verticalDiff)
                        }
                    }
                }
                last = tp
            }
            updateCoordinateRegion()
        }
    }
    
    /// Thins out the track by removing points closer than `minDistance` meters
    /// to the last kept point. The first and last points are always kept.
    ///
    /// - Warning: Crashes for a track with exactly one point (invalid range
    ///   `1..<0`). Currently not used.
    ///
    /// - Parameter minDistance: The minimum distance in meters between kept points.
    func setMinimalTrackpointDistances(minDistance: CGFloat){
        if !trackpoints.isEmpty{
            var removables = MapPointList()
            var last : Mappoint = trackpoints.first!
            for idx in 1..<trackpoints.count - 1{
                let tp = trackpoints[idx]
                let distance = last.coordinate.distance(to: tp.coordinate)
                if distance < minDistance{
                    removables.append(tp)
                }
                else{
                    last = tp
                }
            }
            trackpoints.removeAll(where: { tp1 in
                removables.contains(where: { tp2 in
                    tp1 == tp2
                })
            })
        }
        updateFromTrackpoints()
    }
    
    /// Recomputes ``coordinateRegion`` and ``centerCoordinate`` from the trackpoints.
    func updateCoordinateRegion(){
        coordinateRegion = trackpoints.coordinateRegion
        centerCoordinate = coordinateRegion?.center
    }
    
    /// Writes the track as a GPX file to the temporary directory, e.g. for sharing.
    ///
    /// The file name is `track_<name>_<start time>.gpx`, with spaces in the
    /// name replaced by underscores.
    ///
    /// - Returns: The file URL, or `nil` if the file could not be written.
    func createGPXFile() -> URL?{
        let fileName = name.replacingOccurrences(of: " ", with: "_")
        if let url = URL(string: "track_\(fileName)_\(startTime.fileNameString).gpx", relativeTo: URL.temporaryDirectory){
            let s = gpxString()
            if let data = s.data(using: .utf8){
                return FileManager.default.saveFile(data : data, url: url) ? url : nil
            }
        }
        return nil
    }
    
    /// Returns the track as a GPX 1.1 document with one track segment.
    ///
    /// - Note: The name is inserted without XML escaping, so names containing
    ///   `<` or `&` produce an invalid file.
    func gpxString() -> String{
        var str = """
            <?xml version='1.0' encoding='UTF-8'?>
            <gpx version="1.1" creator="OSM Maps" xmlns="http://www.topografix.com/GPX/1/1" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:schemaLocation="http://www.topografix.com/GPX/1/1 http://www.topografix.com/GPX/1/1/gpx.xsd">
                <metadata>
                    <name>\(name)</name>
                </metadata>
                <trk>
                    <trkseg>
            """
            for tp in trackpoints{
                str += tp.gpxString
            }
            str += """
        
                </trkseg>
            </trk>
        </gpx>
        """
        return str
    }
    
}

extension Track{
    
#if !os(watchOS)

    /// Returns the data of the preview image file, if it exists.
    func getPreviewFile() -> Data?{
        FileManager.default.readFile(url: previewURL)
    }

    /// Makes sure the preview image exists.
    ///
    /// If the file is missing, it is created in the background with
    /// ``TrackImageCreator``, and ``previewExists`` is set when done.
    func assertPreview(){
        if FileManager.default.fileExists(url: previewURL){
            if !previewExists{
                previewExists = true
            }
        } else{
            Task{
                if await TrackImageCreator.createImage(track: self){
                    await MainActor.run{
                        previewExists = true
                    }
                }
            }
        }
    }

    /// Returns the preview image, or `nil` if it does not exist (yet).
    func getPreview() -> UIImage?{
        if previewExists, let data = getPreviewFile(){
            return UIImage(data: data) ?? nil
        }
        return nil
    }
    
    /// Deletes the files that belong to the track (the preview image).
    /// Call this before removing the track from ``TrackList``.
    func prepareToDelete(){
        if FileManager.default.fileExists(url: previewURL){
            FileManager.default.deleteFile(url: previewURL)
        }
    }
    
#else

    /// Does nothing on watchOS; there are no preview images.
    func assertPreview(){
    }

    /// Does nothing on watchOS; there are no track files.
    func prepareToDelete(){
    }
    
#endif
}

/// GPX import. See ``Track/loadFromFile(gpxUrl:result:)``.
extension Track : XMLParserDelegate{

    /// Starts a new trackpoint at each `trkpt` element with valid `lat` and
    /// `lon` attributes.
    func parser(_ parser: XMLParser, didStartElement elementName: String, namespaceURI: String?, qualifiedName qName: String?, attributes attributeDict: [String : String]) {
        currentTag = elementName
        switch elementName{
        case "trkpt":
            guard let latString = attributeDict["lat"], let lonString = attributeDict["lon"] else { return }
            guard let lat = Double(latString), let lon = Double(lonString) else { return }
            guard let latDegrees = CLLocationDegrees(exactly: lat), let lonDegrees = CLLocationDegrees(exactly: lon) else { return }
            currentPoint = Trackpoint(coordinate: CLLocationCoordinate2D(latitude: latDegrees, longitude: lonDegrees))
        default :
            break
        }
    }
    
    /// Reads the text of `name`, `time` (ISO 8601) and `ele` (meters) elements.
    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if string.isEmpty{
            return
        }
        switch currentTag{
        case "name":
            name += string
        case "time":
            if let point = currentPoint, let timestamp = string.ISO8601Date(){
                point.timestamp = timestamp
            }
        case "ele":
            if let point = currentPoint, let dist = CLLocationDistance(string){
                point.altitude =  dist
            }
        default:
            break
        }
    }

    /// Adds the finished trackpoint to the track at the end of each `trkpt` element.
    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        switch elementName{
        case "trkpt":
            if let point = currentPoint{
                trackpoints.append(point)
                currentPoint = nil
            }
        default:
            break
        }
        currentTag = nil
    }
    
}

extension [Track]{
    
    /// Sorts the tracks by ``Track/creationDate``.
    mutating func sortByDate(ascending: Bool){
        if ascending{
            self.sort(by: { $0.creationDate < $1.creationDate})
        }
        else{
            self.sort(by: { $0.creationDate > $1.creationDate})
        }
    }
    
}
