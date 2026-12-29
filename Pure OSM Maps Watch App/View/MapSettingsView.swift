/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// Settings for the map: base map, overlays, preloading and clearing the tile cache.
///
/// On iOS the preload controls are embedded; on watchOS they open as a
/// separate screen.
///
/// Each overlay of ``MapSources`` has its own toggle.
struct MapSettingsView: View {

    /// The ``TileSource/name`` of the selected base map.
    @State var sourceName:String = MapSources.shared.tileSource.name
    @State var mapSources = MapSources.shared
    @State var phoneConnector = PhoneConnector.shared

    var body: some View {
        ScrollView {
            VStack(alignment: Statics.scrollAlignment) {
                Text("tileSource".localizeWithColon())
                Spacer(minLength: 10)
                Picker("", selection: $sourceName) {
                    ForEach(mapSources.tileSources, id: \.self.name) { option in
                        Text(option.displayName)
                            .tag(option.name)
                    }
                }
                .defaultPickerStyle()
                .onChange(of: sourceName) { oldValue, newValue in
                    print("source name changed from \(oldValue) to \(newValue)")
                    if let newSource = MapSources.shared.tileSources.first(where: { $0.name == newValue }) {
                        TileProvider.shared.tileSourcesChanged()
                        print("set tileSource to \(newSource.name)")
                        MapSources.shared.selectTileSource(newSource)
                    }
                }
                Spacer(minLength: 20)
                Text("overlays".localizeWithColon())
                Spacer(minLength: 10)
                ForEach(mapSources.overlaySources) { overlay in
                    Toggle(overlay.displayName, isOn: Binding(
                        get: { overlay.active },
                        set: { mapSources.activateOverlay(overlay, active: $0) }))
                        .defaultToggleStyle()
                }
                Spacer(minLength: 20)
                NavigationLink(value: NavigationDestination.preload) {
                    Text("preloadTiles".localize())
                }
                Spacer(minLength: 20)
                Button("clearMapTiles".localize(), action: {
                    TileProvider.shared.resetTileDirectories()
                    })
                    .foregroundStyle(.red)
                Spacer(minLength: 10)
                HStack{
                    Button("loadMapSources".localize()) {
                        phoneConnector.requestTileSources()
                    }
                    .foregroundColor(.blue)
                    Spacer()
                    requestStateImage(phoneConnector.tileSourcesState)
                }
            }
        }
        .padding(Statics.defaultPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .defaultNavStyle("mapSettings".localize())
    }
    
    /// The status icon of a request to the phone.
    @ViewBuilder
    private func requestStateImage(_ state: PhoneConnector.RequestState) -> some View{
        switch state{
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
}
    
#Preview {
    NavigationStack{
        MapSettingsView()
    }
}

