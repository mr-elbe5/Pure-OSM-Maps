/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// Platform-dependent layout constants for the shared views.
struct Statics{

    /// `true` on iOS, `false` on watchOS.
    #if os(iOS)
    static var mobile = true
    #elseif os(watchOS)
    static var mobile = false
    #endif

    /// Alignment of scrolling content: leading on iOS, centered on watchOS.
    static var scrollAlignment = mobile ? HorizontalAlignment.leading : HorizontalAlignment.center
    /// Padding of views: 20 on iOS, none on watchOS.
    static var defaultPadding:CGFloat = mobile ? 20 : 0
    
}

