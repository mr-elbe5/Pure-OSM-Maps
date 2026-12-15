/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import SwiftUI
import CoreLocation


struct RoundButtonMod: ViewModifier {
    
    func body(content: Content) -> some View {
        content
            .labelStyle(.iconOnly)
            .foregroundStyle(.black)
            .font(.system(size: 24))
            .tint(.clear)
            .frame(width: 30, height: 30)
            .clipShape(.circle)
    }
}

struct HintMod: ViewModifier {
    
    func body(content: Content) -> some View {
        content
            .font(.system(size: 12))
    }
}

extension View{
    
    func roundButton() -> some View {
        modifier(RoundButtonMod())
    }
    
    func hint() -> some View {
        modifier(HintMod())
    }
    
}



