/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import UIKit
import AVFoundation

/// The device orientation and a matching rotation angle.
/// - Note: Currently not used; ``orientation`` is never updated.
class OrientationStatus {

    /// The app-wide orientation status.
    static let shared = OrientationStatus()

    /// The last known device orientation.
    var orientation = UIDeviceOrientation.unknown

    /// A rotation angle in degrees for the orientation, or `nil` for
    /// orientations other than portrait and landscape.
    var rotationAngle: CGFloat?{
        switch OrientationStatus.shared.orientation {
        case .portrait: return 90
        case .landscapeLeft: return 0
        case .landscapeRight: return 180
        default: return nil
        }
    }
    
}
