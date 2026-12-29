/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// General settings: location display, following, track recording filters,
/// and on watchOS background following, heart rate, a phone connection test,
/// and loading the map sources and the prepared route from the phone.
///
/// Each change is saved right away.
struct RouteStatusView: View {
    
    @State var phoneConnector = PhoneConnector.shared
    @State var preparedRoute = PreparedRoute.shared
    @State var mapStatus = MapStatus.shared
    @State var settings = Settings.shared
    
    var body: some View {
        ScrollView {
            VStack(alignment: Statics.scrollAlignment) {
                if !preparedRoute.isEmpty{
                    Toggle(isOn: $preparedRoute.isVisible) {
                        Text("showPreparedRoute".localize())
                    }
                    .defaultToggleStyle()
                    .onChange(of: preparedRoute.isVisible){
                        preparedRoute.save()
                    }
                    Spacer(minLength: 20)
                    if let coordinate = preparedRoute.centerCoordinate, let rect = preparedRoute.coordinateRegion?.worldRect{
                        Button("centerPreparedRoute".localize()) {
                            MapStatus.shared.moveToCoordinateAtZoom(coordinate, zoom: World.getZoomToFit(worldRect: rect, scaledSize: mapStatus.getViewSize()))
                            settings.followLocation = false
                            settings.save()
                            NavigationModel.shared.popToRoot()
                        }
                        .foregroundColor(.blue)
                        Spacer(minLength: 20)
                    }
                }
                HStack{
                    Button("loadPreparedRoute".localize()) {
                        phoneConnector.requestPreparedRoute()
                    }
                    .foregroundColor(.blue)
                    Spacer()
                    switch phoneConnector.preparedRouteState{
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
                if !preparedRoute.isEmpty{
                    Spacer(minLength: 10)
                    Button("removePreparedRoute".localize(), role: .destructive) {
                        preparedRoute.reset()
                        PhoneConnector.shared.preparedRouteState = .notRequested
                    }
                }
            }
        }
        .padding(Statics.defaultPadding)
        .navigationTitle("preparedRoute".localize())
    }
}

#Preview {
    RouteStatusView()
}
