/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation

/// Simple key-based storage for app state, as files in
/// ``BasePaths/statusDirURL`` (`Application Support/status`).
///
/// Codable values are stored as `<key>.json`, strings as `<key>.txt`.
/// Used for settings, map status, tile source lists, search status and
/// the track list. Each save writes the whole value.
class StatusManager {

    /// The app-wide storage.
    static let shared = StatusManager()

    /// The file for a string value.
    private func url(key: String) -> URL {
        return BasePaths.statusDirURL.appendingPathComponent(key + ".txt")
    }

    /// Reads a string value, or `nil` if there is none.
    /// - Note: Currently not used.
    func getString(key: String) -> String? {
        return FileManager.default.readTextFile(url: url(key: key))
    }

    /// Reads and decodes a JSON value, or `nil` if there is none or it can't
    /// be decoded.
    func getCodable<T : Codable>(key: String) -> T? {
        return FileManager.default.readJsonFile(storeKey: key, from: BasePaths.statusDirURL)
    }

    /// Saves a string value.
    /// - Returns: Whether the file was written.
    /// - Note: Currently not used.
    @discardableResult
    func saveString(key: String, value: String) -> Bool{
        return FileManager.default.saveFile(text: value, url: url(key: key))
    }

    /// Encodes a value as JSON and saves it.
    /// - Returns: Whether the file was written.
    @discardableResult
    func saveCodable(key: String, value: Codable) -> Bool{
        return FileManager.default.saveJsonFile(data: value, storeKey: key, to: BasePaths.statusDirURL)
    }
    
}
