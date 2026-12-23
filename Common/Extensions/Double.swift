/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation

extension Double{
    
    /// The value rounded to `num` decimal places.
    func withMaxDigits(num: Int) -> Double{
        let factor = pow(10,Double(num))
        return (self*factor).rounded()/factor
    }
    
}
