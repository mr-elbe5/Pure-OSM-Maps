/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

struct Statics{
    
    #if os(iOS)
    static var mobile = true
    #elseif os(watchOS)
    static var mobile = false
    #endif
    
    static var scrollAlignment = mobile ? HorizontalAlignment.leading : HorizontalAlignment.center
    static var defaultPadding:CGFloat = mobile ? 20 : 0
    
}

