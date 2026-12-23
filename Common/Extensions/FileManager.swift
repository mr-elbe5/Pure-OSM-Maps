/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation

/// File helpers used throughout the app: reading, writing, copying and
/// deleting files and directories.
///
/// Errors are logged and reported as `nil`, `false` or a count instead of
/// being thrown. The `save…` methods delete an existing file first, then
/// write atomically.
extension FileManager {
    
    func fileExists(dirPath: String, fileName: String) -> Bool{
        return fileExists(atPath: dirPath.appendingPathComponent(fileName))
    }
    
    func fileExists(url: URL) -> Bool{
        return FileManager.default.fileExists(atPath: url.path)
    }
    
    func isDirectory(url: URL) -> Bool{
        var isDir:ObjCBool = true
        return fileExists(atPath: url.path, isDirectory: &isDir) && isDir.boolValue
    }
    
    func readFile(url: URL) -> Data?{
        if let fileData = contents(atPath: url.path){
            return fileData
        }
        return nil
    }
    
    func readTextFile(url: URL) -> String?{
        do{
            let string = try String(contentsOf: url, encoding: .utf8)
            return string
        }
        catch{
            return nil
        }
    }
    
    /// Reads and decodes `<storeKey>.json` in a directory.
    func readJsonFile<T : Codable>(storeKey : String, from dir: URL) -> T?{
        let url = dir.appendingPathComponent(storeKey + ".json")
        if let string = readTextFile(url: url){
            return T.fromJSON(encoded: string)
        }
        return nil
    }
    
    @discardableResult
    func assertDirectory(url: URL) -> Bool{
        var isDir:ObjCBool = true
        if !fileExists(atPath: url.path, isDirectory: &isDir) {
            do{
                try createDirectory(at: url, withIntermediateDirectories: true)
                print("created directory: \(url.path)")
            }
            catch let err{
                print("FileController could not create directory \(url.path)", err)
                return false
            }
        }
        return true
    }
    
    @discardableResult
    /// Creates the parent directory of a file URL if it doesn't exist.
    func assertDirectoryFor(url: URL) -> Bool{
        let dirUrl = url.deletingLastPathComponent()
        var isDir:ObjCBool = true
        if !fileExists(atPath: dirUrl.path, isDirectory: &isDir) {
            do{
                try createDirectory(at: dirUrl, withIntermediateDirectories: true)
            }
            catch let err{
                print("FileController could not create directory", err)
                return false
            }
        }
        return true
    }
    
    @discardableResult
    func saveFile(data: Data, url: URL) -> Bool{
        do{
            try? FileManager.default.removeItem(at: url)
            try data.write(to: url, options: .atomic)
            return true
        } catch let err{
            print("FileController could not save file", err)
            return false
        }
    }
    
    @discardableResult
    func saveFile(text: String, url: URL) -> Bool{
        do{
            try? FileManager.default.removeItem(at: url)
            try text.write(to: url, atomically: true, encoding: .utf8)
            return true
        } catch let err{
            print("FileController could not save file", err)
            return false
        }
    }
    
    @discardableResult
    /// Encodes a value as JSON and saves it as `<storeKey>.json` in a directory.
    func saveJsonFile(data: Codable, storeKey : String, to dir: URL) -> Bool{
        let value = data.toJSON()
        let url = dir.appendingPathComponent(storeKey + ".json")
        return saveFile(text: value, url: url)
    }
    
    @discardableResult
    func copyFile(name: String,fromDir: URL, toDir: URL, replace: Bool = false) -> Bool{
        do{
            if replace && fileExists(url: toDir.appendingPathComponent(name)){
                _ = deleteFile(url: toDir.appendingPathComponent(name))
            }
            try copyItem(at: fromDir.appendingPathComponent(name), to: toDir.appendingPathComponent(name))
            return true
        } catch let err{
            print("FileController could not copy file", err)
            return false
        }
    }
    
    @discardableResult
    func copyFile(fromURL: URL, toURL: URL, replace: Bool = false) -> Bool{
        do{
            if replace && fileExists(url: toURL){
                _ = deleteFile(url: toURL)
            }
            try FileManager.default.copyItem(at: fromURL, to: toURL)
            return true
        } catch let err{
            print("FileController could not copy file", err)
            return false
        }
    }
    
    @discardableResult
    func moveFile(fromURL: URL, toURL: URL, replace: Bool = false) -> Bool{
        do{
            if replace && fileExists(url: toURL){
                _ = deleteFile(url: toURL)
            }
            try FileManager.default.moveItem(at: fromURL, to: toURL)
            return true
        } catch let err{
            print("FileController could not move file", err)
            return false
        }
    }
    
    @discardableResult
    func renameFile(dirURL: URL, fromName: String, toName: String) -> Bool{
        do{
            try moveItem(at: dirURL.appendingPathComponent(fromName),to: dirURL.appendingPathComponent(toName))
            return true
        }
        catch {
            return false
        }
    }
    
    @discardableResult
    func deleteFile(url: URL) -> Bool{
        do{
            try FileManager.default.removeItem(at: url)
            return true
        }
        catch {
            return false
        }
    }
    
    func listAllFiles(dirPath: String) -> Array<String>{
        do{
            return try FileManager.default.contentsOfDirectory(atPath: dirPath)
        }
        catch{
            return []
        }
    }
    
    func listAllURLs(dirURL: URL) -> Array<URL>{
        let names = listAllFiles(dirPath: dirURL.path)
        var urls = Array<URL>()
        for name in names{
            urls.append(dirURL.appendingPathComponent(name))
        }
        return urls
    }
    
    @discardableResult
    /// Deletes all items directly in a directory (including subdirectories)
    /// and returns how many were deleted.
    func deleteAllFiles(dirURL: URL) -> Int{
        let names = listAllFiles(dirPath: dirURL.path)
        var count = 0
        for name in names{
            if deleteFile(url: dirURL.appendingPathComponent(name)){
                print("deleted \(name)")
                count += 1
            }
        }
        print("deleted \(count) file(s)")
        return count
    }
    
    @discardableResult
    func deleteTemporaryFiles() -> Int{
        deleteAllFiles(dirURL: temporaryDirectory)
    }
    
}
