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
struct SettingsView: View {
    
    @State var settings = Settings.shared
    #if os(watchOS)
    @State var phoneConnector = PhoneConnector.shared
    @State var preparedRoute = PreparedRoute.shared
    var watchOnly = true
    var mobileOnly = false
    #endif
    
    var body: some View {
        ScrollView {
            VStack(alignment: Statics.scrollAlignment) {
                Text("settings".localize()).font(Font.headline)
                Spacer(minLength: 20)
                Toggle(isOn: $settings.showCurrentLocation) {
                    Text("showCurrentLocation".localize())
                    }
                .defaultToggleStyle()
                .onChange(of: settings.showCurrentLocation) { oldValue, newValue in
                    Settings.shared.save()
                }
                Spacer()
                Toggle(isOn: $settings.showDirection) {
                    Text("showDirection".localize())
                    }
                .defaultToggleStyle()
                .onChange(of: settings.showDirection) { oldValue, newValue in
                    Settings.shared.save()
                    LocationService.shared.updateShowDirection()
                }
                Spacer()
                Toggle(isOn: $settings.followLocation) {
                    Text("followLocation".localize())
                    }
                .defaultToggleStyle()
                .onChange(of: settings.followLocation) { oldValue, newValue in
                    settings.save()
                }
#if os(watchOS)
                Toggle(isOn: $settings.followInBackground) {
                    Text("followInBackground".localize())
                    }
                .defaultToggleStyle()
                .onChange(of: settings.followInBackground) { oldValue, newValue in
                    settings.save()
                }
                Text("followInBackgroundHint".localize())
                    .hint()
                Toggle(isOn: $settings.showHeartRate) {
                    Text("showHeartrate".localize())
                    }
                .defaultToggleStyle()
                .onChange(of: settings.showHeartRate) { oldValue, newValue in
                    Settings.shared.save()
                }
                Spacer(minLength: 20)
#endif
                Toggle(isOn: $settings.countTrackpoints) {
                    Text("countTrackpoints".localize())
                    }
                .defaultToggleStyle()
                .onChange(of: settings.countTrackpoints) { oldValue, newValue in
                    Settings.shared.save()
                }
                Spacer(minLength: 20)
                Text("trackpointInterval".localizeWithColon())
                Picker("", selection: $settings.trackpointInterval) {
                    ForEach(TrackpointInterval.allCases) { option in
                        Text("\(option.rawValue)s")
                    }
                }
                .defaultPickerStyle()
                .onChange(of: settings.trackpointInterval) { oldValue, newValue in
                    Settings.shared.save()
                }
                Text("trackpointIntervalHint".localize())
                    .hint()
                Spacer(minLength: 10)
                Text("distanceFilter".localizeWithColon())
                Picker("", selection: $settings.distanceFilter) {
                    ForEach(LocationDistance.allCases) { option in
                        if option == .gps{
                            Text("gpsAccuracy".localize())
                        }
                        else{
                            Text("\(option.rawValue)m")
                        }
                    }
                }
                .defaultPickerStyle()
                .onChange(of: settings.distanceFilter) { oldValue, newValue in
                    LocationService.shared.updateDistanceFilter()
                    Settings.shared.save()
                }
                Text("distanceFilterHint".localize())
                    .hint()
#if os(watchOS)
                Spacer(minLength: 20)
                HStack{
                    Button("testConnection".localize()) {
                        phoneConnector.requestConnection()
                    }
                    .foregroundColor(.blue)
                    Spacer()
                    switch phoneConnector.connectionState{
                    case .connectionEstablished:
                        Image(systemName: "checkmark")
                            .foregroundColor(.green)
                    case .connectionFailed:
                        Image(systemName: "xmark.circle")
                            .foregroundColor(.red)
                    case .connectionNotTested:
                        Image(systemName: "questionmark")
                            .foregroundColor(.yellow)
                    }
                }
                Spacer(minLength: 10)
                HStack{
                    Button("loadMapSources".localize()) {
                        phoneConnector.requestTileSources()
                    }
                    .foregroundColor(.blue)
                    Spacer()
                    requestStateImage(phoneConnector.tileSourcesState)
                }
                Spacer(minLength: 10)
                HStack{
                    Button("loadPreparedRoute".localize()) {
                        phoneConnector.requestPreparedRoute()
                    }
                    .foregroundColor(.blue)
                    Spacer()
                    requestStateImage(phoneConnector.preparedRouteState)
                }
                if !preparedRoute.isEmpty{
                    Spacer(minLength: 10)
                    Button("removePreparedRoute".localize(), role: .destructive) {
                        phoneConnector.removePreparedRoute()
                    }
                }
#endif
            }
        }
        .padding(Statics.defaultPadding)
        .navigationTitle("settings".localize())
    }
    
#if os(watchOS)
    /// The status icon of a request to the phone. `empty` (the phone had no
    /// prepared route) is shown as a gray dash.
    @ViewBuilder
    private func requestStateImage(_ state: PhoneConnector.RequestState) -> some View{
        switch state{
        case .succeeded:
            Image(systemName: "checkmark")
                .foregroundColor(.green)
        case .empty:
            Image(systemName: "minus")
                .foregroundColor(.gray)
        case .failed:
            Image(systemName: "xmark.circle")
                .foregroundColor(.red)
        case .notRequested:
            Image(systemName: "questionmark")
                .foregroundColor(.yellow)
        }
    }
#endif
}

#Preview {
    SettingsView()
}
