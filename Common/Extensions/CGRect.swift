/*
 OSM Maps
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
    
    /// Intended to grow the rectangle by `size` on each side.
    ///
    /// - Warning: The parameter `size` hides the rectangle's own `size`, so
    ///   the new width and height are 3 × the parameter instead of the old size
    ///   plus 2 × the parameter.
    func expandBy(size: CGSize) -> CGRect{
        CGRect(origin: CGPoint(x: origin.x - size.width, y: origin.y - size.height), size: CGSize(width: size.width + 2*size.width, height: size.height + 2*size.height))
    }
    
}
