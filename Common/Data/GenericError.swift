/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation

/// An error with a text, which is used as a localization key.
/// - Note: Currently not used.
struct GenericError: Error {

    /// The error text or localization key.
    var text: String

    init(_ text: String){
        self.text = text
    }

    /// The localized text.
    ///
    /// - Note: The type does not conform to `LocalizedError`, so
    ///   `localizedDescription` does not use this value.
    var errorDescription: String? {
        return text.localize()
    }
    
}
