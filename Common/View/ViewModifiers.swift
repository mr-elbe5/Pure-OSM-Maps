/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import SwiftUI
import CoreLocation

struct HintMod: ViewModifier {
    
    func body(content: Content) -> some View {
        content
            .font(.system(size: 12))
    }
}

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

struct DefaultToggleMod: ViewModifier {
    
    func body(content: Content) -> some View {
#if os(iOS)
        content
            .toggleStyle(.checkboxStyle)
#else
        content
            .toggleStyle(.switch)
#endif
    }
}

struct DefaultPickerMod: ViewModifier {
    
    func body(content: Content) -> some View {
#if os(iOS)
        content
            .pickerStyle(.segmented)
#else
        content
            .pickerStyle(.navigationLink)
#endif
    }
}

struct DefaultNavMod: ViewModifier {
    
    private var title: String
    
    init(_ title: String) {
        self.title = title
    }
    
    func body(content: Content) -> some View {
#if os(iOS)
        content
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.inline)
#else
        content
            .navigationTitle(title)
            .navigationBarTitleDisplayMode(.automatic)
#endif
    }
}

extension View{
    
    func roundButton() -> some View {
        modifier(RoundButtonMod())
    }
    
    func defaultToggleStyle() -> some View{
        modifier(DefaultToggleMod())
    }
    
    func defaultPickerStyle() -> some View{
        modifier(DefaultPickerMod())
    }
    
    func defaultNavStyle(_ title: String) -> some View{
        modifier(DefaultNavMod(title))
    }
    
    func hint() -> some View {
        modifier(HintMod())
    }
    
    func topButton() -> some View {
        modifier(TopButtonMod())
    }
    
    func grayMenu() -> some View {
        modifier(GrayMenuMod())
    }
    
}





