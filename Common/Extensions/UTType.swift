/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import UniformTypeIdentifiers

@available(macOS 11.0, iOS 14.0, *)
public extension UTType {
    
    /// GPX type, declared in the app's Info.plist under UTImportedTypeDeclarations.
    static var gpx: UTType {
        UTType(importedAs: "com.topografix.gpx", conformingTo: .xml)
    }
    
}
