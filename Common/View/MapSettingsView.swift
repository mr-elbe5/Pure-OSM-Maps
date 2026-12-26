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
/// The overlay toggles set ``OverlayTileSource/active`` and copy the active
/// overlays to `Settings.shared.overlayTileSources`, which the map draws.
struct MapSettingsView: View {
    
    @State var settings = Settings.shared
    @State var sourceName:String = Settings.shared.tileSource.displayName
    @State var overlaySources: OverlayTileSources = OverlayTileSources.shared
    @State var overlayActive: [Bool] = OverlayTileSources.shared.map { $0.active }
    
    var body: some View {
        ScrollView {
            VStack(alignment: Statics.scrollAlignment) {
                Text("tileSource".localizeWithColon())
                Spacer(minLength: 10)
                Picker("", selection: $sourceName) {
                    ForEach(TileSources.shared, id: \.self.displayName) { option in
                        Text(option.displayName)
                    }
                }
                .defaultPickerStyle()
                .onChange(of: sourceName) { oldValue, newValue in
                    print("source name changed from \(oldValue) to \(newValue)")
                    if let newSource = TileSources.shared.first(where: { $0.displayName == newValue }) {
                        Settings.shared.tileSource = newSource
                        TileProvider.shared.tileSourcesChanged()
                        print("set tileSource to \(newSource.name)")
                        Settings.shared.save()
                        MapStatus.shared.updateTiles()
                    }
                }
                Spacer(minLength: 20)
                Text("overlays".localizeWithColon())
                Spacer(minLength: 10)
                ForEach(overlayActive.indices, id: \.self) { i in
                    Toggle(overlaySources[i].displayName, isOn: $overlayActive[i])
                        .defaultToggleStyle()
                }
                .onChange(of: overlayActive) { oldValue, newValue in
                    for (i, active) in newValue.enumerated() where i < overlaySources.count {
                        overlaySources[i].active = active
                    }
                    OverlayTileSources.shared.save()
                    // the map draws the overlays from the settings, in list order
                    Settings.shared.overlayTileSources = OverlayTileSources.shared.filter { $0.active }
                    Settings.shared.save()
                    MapStatus.shared.updateTiles()
                }
#if !os(watchOS)
                Spacer(minLength: 20)
                NavigationLink(value: NavigationDestination.editMapSources) {
                    Text("editMapSources".localize())
                }
#endif
                Spacer(minLength: 20)
#if os(watchOS)
                NavigationLink(value: NavigationDestination.preload) {
                    Text("preloadTiles".localize())
                }
#else
                Text("preloadTiles".localize()).font(Font.headline)
                Spacer(minLength: 20)
                PreloadView()
                #endif
                Spacer(minLength: 20)
                Button("clearMapTiles".localize(), action: {
                    TileProvider.shared.resetTileDirectories()
                    })
                    .foregroundStyle(.red)
            }
        }
        .padding(Statics.defaultPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .defaultNavStyle("mapSettings".localize())
    }
}
    
#Preview {
    NavigationStack{
        MapSettingsView()
    }
}

