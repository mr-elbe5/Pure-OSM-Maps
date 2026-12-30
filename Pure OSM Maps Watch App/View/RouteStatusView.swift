/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// General settings: location display, following, track recording filters,
/// and on watchOS background following, heart rate, a phone connection test,
/// and loading the map sources and the route from the phone.
///
/// Each change is saved right away.
struct RouteStatusView: View {
    
    @State var phoneConnector = PhoneConnector.shared
    @State var route = Route.shared
    @State var mapStatus = MapStatus.shared
    @State var settings = Settings.shared
    
    var body: some View {
        ScrollView {
            VStack(alignment: Statics.scrollAlignment) {
                if !route.isEmpty{
                    Toggle(isOn: $route.isVisible) {
                        Text("showRoute".localize())
                    }
                    .defaultToggleStyle()
                    .onChange(of: route.isVisible){
                        if route.isVisible{
                            route.moveMapToRoute()
                        }
                        route.save()
                    }
                    Spacer(minLength: 20)
                }
                HStack{
                    Button("loadRoute".localize()) {
                        phoneConnector.requestRoute()
                    }
                    .foregroundColor(.blue)
                    Spacer()
                    switch phoneConnector.routeState{
                    case .succeeded:
                        Image(systemName: "checkmark")
                            .foregroundColor(.green)
                    case .failed:
                        Image(systemName: "xmark.circle")
                            .foregroundColor(.red)
                    case .notRequested:
                        Image(systemName: "questionmark")
                            .foregroundColor(.yellow)
                    }
                }
                if !route.isEmpty{
                    Spacer(minLength: 10)
                    Button("unloadRoute".localize(), role: .destructive) {
                        route.reset()
                        PhoneConnector.shared.routeState = .notRequested
                    }
                }
            }
        }
        .padding(Statics.defaultPadding)
        .navigationTitle("route".localize())
    }
}

#Preview {
    RouteStatusView()
}
