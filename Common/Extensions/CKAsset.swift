/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CloudKit

/// CloudKit helper: reads the asset's file. Part of a CloudKit sync layer that
/// the app does not use yet.
extension CKAsset{
    
    var data: Data? {
        if let url = fileURL {
            return FileManager.default.readFile(url: url)
        }
        return nil
    }
    
}
