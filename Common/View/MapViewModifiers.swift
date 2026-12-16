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

struct TopButtonMod: ViewModifier {
    
    func body(content: Content) -> some View {
        content
            .labelStyle(.iconOnly)
            .foregroundStyle(.white)
            .font(.system(size: 24))
            .tint(.clear)
            .frame(width: 30, height: 30)
            .padding(5)
            .clipShape(.circle)
    }
}

struct GrayMenuMod: ViewModifier {
    
    func body(content: Content) -> some View {
        content
            .background(Color(red: 0.949, green: 0.949, blue: 0.97, opacity: 0.5))
            .cornerRadius(10)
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
    
    func topButton() -> some View {
        modifier(TopButtonMod())
    }
    
    func grayMenu() -> some View {
        modifier(GrayMenuMod())
    }
    
    func hint() -> some View {
        modifier(HintMod())
    }
    
}



