/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI
import CoreLocation
import CloudKit

/// A recorded or imported track: an ordered list of trackpoints with summary
/// values (distance, climb and descent, bounding region).
///
/// Tracks are recorded through ``TrackRecorder``, received from the Watch, or
/// imported from GPX files with ``loadFromFile(gpxUrl:result:)``. Saved tracks
/// are kept in ``TrackList`` and stored as JSON.
///
/// ## Summary values
/// ``distance``, ``upDistance``, ``downDistance`` and ``coordinateRegion`` are
/// stored, not computed on the fly. Call ``updateFromTrackpoints()`` after
/// changing ``trackpoints`` directly. ``setTrackpoints(_:)`` does this for you.
///
/// ## Preview image
/// On iOS each track has a JPEG preview in ``BasePaths/previewDirURL``,
/// created by ``TrackImageCreator``. On watchOS the preview methods do nothing.
///
/// ## GPX import
/// `Track` is its own `XMLParserDelegate`. It reads `trkpt` elements with their
/// `ele` and `time` children, and takes the first non-empty `name` outside of
/// trackpoints as ``name``.
@Observable class Track: NSObject, Codable, Identifiable{

    /// Edge length in pixels of the square preview image.
    static var previewSize: CGFloat = 512

    /// Imports a track from a GPX file.
    ///
    /// Distances and region are computed after parsing. `result` is called only
    /// on success: if the file can't be read, isn't valid XML, or has no
    /// trackpoints, nothing is called.
    ///
    /// The track is named by the first non-empty GPX `name` element outside of
    /// trackpoints (usually from `metadata` or `trk`). Without one, it is named
    /// by its start date (see ``setNameByDate()``).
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
            if let gpxName = track.gpxName{
                track.name = gpxName
            }
            else{
                track.setNameByDate()
            }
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
        
    /// The saved keys. Start and end time are not saved; they are derived
    /// from the trackpoints.
    private enum CodingKeys: String, CodingKey {
        case id
        case creationDate
        case name
        case trackpoints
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
    private var currentTag: String? = nil
    /// GPX parsing state: the trackpoint currently being read.
    private var currentPoint: Trackpoint? = nil
    /// GPX parsing state: the text of the `name` element currently being read.
    private var currentName = ""
    /// GPX parsing result: the first non-empty track name, if any.
    private var gpxName: String? = nil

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

    /// The time from the first to the last trackpoint.
    var duration : TimeInterval{
        startTime.distance(to: endTime)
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
    ///
    /// Contains a version, so previews rendered with an older image geometry
    /// (see ``PreviewGeometry``) are not used and get created again.
    var fileName: String{
        "track_v2_\(id).jpg"
    }

    /// The location of the preview image, in the caches directory.
    var previewURL: URL{
        BasePaths.previewDirURL.appendingPathComponent(fileName)
    }

    /// The location of a preview image from before the file name had a version.
    var legacyPreviewURL: URL{
        BasePaths.previewDirURL.appendingPathComponent("track_\(id).jpg")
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
    
    /// Sets a localized name containing the start date and time.
    func setNameByDate(){
        name = "tourOf".localize(s: startTime.dateTimeString)
    }
    
    /// Replaces all trackpoints, recomputes the summary values, and names the
    /// track by its start date (see ``setNameByDate()``).
    /// An empty list is ignored.
    func setTrackpoints(_ trackpoints: TrackpointList){
        if !trackpoints.isEmpty{
            self.trackpoints = trackpoints
            updateFromTrackpoints()
            setNameByDate()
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
    
    /// Removes all trackpoints before (or after) the point at `index` and
    /// recomputes the summary values. The point at `index` is kept.
    ///
    /// Nothing happens if `index` is out of range or if fewer than two points
    /// would remain.
    ///
    /// - Returns: `true` if trackpoints were removed.
    @discardableResult
    func cutTrackpoints(at index: Int, before: Bool) -> Bool{
        guard trackpoints.indices.contains(index) else { return false }
        let remaining = before ? trackpoints.count - index : index + 1
        guard remaining >= 2, remaining < trackpoints.count else { return false }
        if before{
            trackpoints.removeSubrange(0..<index)
        }
        else{
            trackpoints.removeSubrange((index + 1)...)
        }
        updateFromTrackpoints()
        return true
    }

    /// Recomputes ``coordinateRegion`` and ``centerCoordinate`` from the trackpoints.
    func updateCoordinateRegion(){
        coordinateRegion = trackpoints.coordinateRegion
        centerCoordinate = coordinateRegion?.center
    }
    
    /// Writes the track as a GPX file to the temporary directory, e.g. for sharing.
    ///
    /// The file name is `track_<name>_<start time>.gpx`. Characters of the name
    /// other than ASCII letters, digits, `-` and `_` are replaced by `_`
    /// (see ``String/fileNameSafe``).
    ///
    /// - Returns: The file URL, or `nil` if the file could not be written.
    func createGPXFile() -> URL?{
        let fileName = "track_\(name.fileNameSafe)_\(startTime.fileNameString.fileNameSafe).gpx"
        let url = URL.temporaryDirectory.appendingPathComponent(fileName)
        if let data = gpxString().data(using: .utf8){
            return FileManager.default.saveFile(data : data, url: url) ? url : nil
        }
        return nil
    }

    /// Returns the track as a GPX 1.1 document with one track segment.
    /// The name is XML-escaped.
    func gpxString() -> String{
        var str = """
            <?xml version='1.0' encoding='UTF-8'?>
            <gpx version="1.1" creator="Pure OSM Maps" xmlns="http://www.topografix.com/GPX/1/1" xmlns:xsi="http://www.w3.org/2001/XMLSchema-instance" xsi:schemaLocation="http://www.topografix.com/GPX/1/1 http://www.topografix.com/GPX/1/1/gpx.xsd">
                <metadata>
                    <name>\(name.xmlEscaped)</name>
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
            // remove an outdated preview from before the versioned file name
            if FileManager.default.fileExists(url: legacyPreviewURL){
                FileManager.default.deleteFile(url: legacyPreviewURL)
            }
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

    /// Deletes the preview image and renders it again, e.g. after the
    /// trackpoints have changed. ``previewExists`` is `false` while rendering.
    func recreatePreview() async{
        await MainActor.run{
            previewExists = false
        }
        if FileManager.default.fileExists(url: previewURL){
            FileManager.default.deleteFile(url: previewURL)
        }
        if await TrackImageCreator.createImage(track: self){
            await MainActor.run{
                previewExists = true
            }
        }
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
    /// The text of an element may arrive in several parts.
    func parser(_ parser: XMLParser, foundCharacters string: String) {
        if string.isEmpty{
            return
        }
        switch currentTag{
        case "name":
            // names of single trackpoints are ignored
            if currentPoint == nil{
                currentName += string
            }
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

    /// Adds the finished trackpoint to the track at the end of each `trkpt`
    /// element, and keeps the first non-empty track name.
    func parser(_ parser: XMLParser, didEndElement elementName: String, namespaceURI: String?, qualifiedName qName: String?) {
        switch elementName{
        case "trkpt":
            if let point = currentPoint{
                trackpoints.append(point)
                currentPoint = nil
            }
        case "name":
            let name = currentName.trim()
            if gpxName == nil, !name.isEmpty{
                gpxName = name
            }
            currentName = ""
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
