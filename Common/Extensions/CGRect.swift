/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation

/// Geometry helpers for rectangles.
extension CGRect{
    
    var center: CGPoint{
        CGPoint(x: origin.x + size.width/2, y: origin.y + size.height/2)
    }
    
    func scaleBy(_ scale: CGFloat) -> CGRect{
        CGRect(origin: CGPoint(x: origin.x*scale, y: origin.y*scale), size: CGSize(width: size.width*scale, height: size.height*scale))
    }
    
    func scaleCenteredBy(_ scale: CGFloat) -> CGRect{
        CGRect(origin: CGPoint(x: origin.x + size.width/2 - size.width*scale/2, y: origin.y + size.height/2 - size.height*scale/2), size: CGSize(width: size.width*scale, height: size.height*scale))
    }
    
    /// Returns the rectangle grown by `deltas.width` on the left and right and
    /// by `deltas.height` on the top and bottom, keeping its center.
    func expandBy(deltas: CGSize) -> CGRect{
        CGRect(origin: CGPoint(x: origin.x - deltas.width, y: origin.y - deltas.height), size: CGSize(width: size.width + 2*deltas.width, height: size.height + 2*deltas.height))
    }
    
}
