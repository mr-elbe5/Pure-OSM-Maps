/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import SwiftUI
import CoreLocation

// Shared styles for the iOS and watchOS views. Use them through the `View`
// extension at the end of this file, e.g. `.roundButton()`.

/// Small text for explanations below a setting.
struct HintMod: ViewModifier {
    
    func body(content: Content) -> some View {
        content
            .font(.system(size: 12))
    }
}

/// A 30-point icon-only button with a black icon, for use over the map.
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

struct IconButtonMod: ViewModifier {
    
    func body(content: Content) -> some View {
        content
            .labelStyle(.iconOnly)
            .foregroundStyle(.black)
            .font(.system(size: 24))
            .tint(.clear)
            .frame(width: 30, height: 30)
    }
}

/// Like ``RoundButtonMod`` with a white icon, for the black top menu.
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

/// A translucent light gray rounded background for button groups.
struct GrayMenuMod: ViewModifier {
    
    func body(content: Content) -> some View {
        content
            .background(Color(red: 0.949, green: 0.949, blue: 0.97, opacity: 0.5))
            .cornerRadius(10)
    }
}

/// Toggles as checkboxes on iOS and switches on watchOS.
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

/// Pickers as segmented controls on iOS and navigation lists on watchOS.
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

/// Sets the navigation title: inline on iOS, automatic on watchOS.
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

    /// Applies ``RoundButtonMod``.
    func roundButton() -> some View {
        modifier(RoundButtonMod())
    }
    
    /// Applies ``IconButtonMod``.
    func iconButton() -> some View {
        modifier(IconButtonMod())
    }

    /// Applies ``DefaultToggleMod``.
    func defaultToggleStyle() -> some View{
        modifier(DefaultToggleMod())
    }

    /// Applies ``DefaultPickerMod``.
    func defaultPickerStyle() -> some View{
        modifier(DefaultPickerMod())
    }

    /// Applies ``DefaultNavMod`` with a title.
    func defaultNavStyle(_ title: String) -> some View{
        modifier(DefaultNavMod(title))
    }

    /// Applies ``HintMod``.
    func hint() -> some View {
        modifier(HintMod())
    }

    /// Applies ``TopButtonMod``.
    func topButton() -> some View {
        modifier(TopButtonMod())
    }

    /// Applies ``GrayMenuMod``.
    func grayMenu() -> some View {
        modifier(GrayMenuMod())
    }
    
}





