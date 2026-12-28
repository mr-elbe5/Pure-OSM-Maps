/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// Lists the base maps and overlays of ``MapSources`` (iOS). Sources can be
/// deleted here, and new ones added.
///
/// A new source is entered as a base URL, e.g. `https://tiles.example.com/topo`.
/// `/{z}/{x}/{y}.png` is appended to it. Before the source is added, the tile
/// `0/0/0` is requested to check that the server answers. If the name is
/// missing or the check fails, an alert explains why the source was not added.
struct EditMapSourcesView: View {

    @State var mapSources: MapSources = MapSources.shared
    @State var newTileSource: String = ""
    @State var newTileSourceName: String = ""
    @State var newOverlaySource: String = ""
    @State var newOverlaySourceName: String = ""
    /// `true` while the URL of a new source is being checked.
    @State private var isChecking = false
    /// The localization key of the reason why a source was not added, if any.
    @State private var addErrorKey: String? = nil

    /// The part of the tile URL after the base URL entered by the user.
    static let tilePathTemplate = "/{z}/{x}/{y}.png"
    /// The placeholder of the URL fields. A `String`, so it is not localized.
    static let urlPlaceholder = "https://"

    var body: some View {
        ScrollView {
            VStack(alignment: .leading) {
                Text("mapSources".localizeWithColon()).font(Font.headline)
                Spacer(minLength: 10)
                ForEach(mapSources.tileSources){ tileSource in
                    HStack{
                        Text(tileSource.displayName)
                        Spacer(minLength: 10)
                        Button(action: {
                            MapSources.shared.removeTileSource(tileSource)
                        }) {Image(systemName: "trash").foregroundColor(.red)
                        }
                    }
                }
                Spacer(minLength: 10)
                Text("newTemplate".localize()).font(Font.headline)
                HStack{
                    Text("url".localizeWithColon())
                    TextField(Self.urlPlaceholder, text: $newTileSource)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .border(.gray)
                    Text(verbatim: Self.tilePathTemplate)
                    Spacer()
                }
                .padding(10)
                HStack{
                    Text("name".localizeWithColon())
                    TextField("myTemplate".localize(), text: $newTileSourceName)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .border(.gray)
                }
                .padding(10)
                Button("addMapSource".localize()){
                    addSource(overlay: false)
                }
                .disabled(isChecking)
                Spacer(minLength: 10)
                Text("overlaySources".localizeWithColon()).font(Font.headline)
                Spacer(minLength: 10)
                ForEach(mapSources.overlaySources){ overlaySource in
                    HStack{
                        Text(overlaySource.displayName)
                        Spacer(minLength: 10)
                        Button(action: {
                            MapSources.shared.removeOverlaySource(overlaySource)
                        }) {Image(systemName: "trash").foregroundColor(.red)
                        }
                    }
                }
                Spacer(minLength: 10)
                Text("newOverlay".localize()).font(Font.headline)
                HStack{
                    Text("url".localizeWithColon())
                    TextField(Self.urlPlaceholder, text: $newOverlaySource)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .border(.gray)
                    Text(verbatim: Self.tilePathTemplate)
                    Spacer()
                }
                .padding(10)
                HStack{
                    Text("name".localizeWithColon())
                    TextField("myOverlay".localize(), text: $newOverlaySourceName)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .border(.gray)
                }
                .padding(10)
                Button("addOverlaySource".localize()){
                    addSource(overlay: true)
                }
                .disabled(isChecking)
                if isChecking{
                    ProgressView()
                        .frame(maxWidth: .infinity)
                }
            }
        }
        .padding(Statics.defaultPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .defaultNavStyle("editMapSources".localize())
        .alert("sourceNotAdded".localize(),
               isPresented: Binding(get: { addErrorKey != nil },
                                    set: { if !$0 { addErrorKey = nil } })) {
            Button("ok".localize(), role: .confirm) {
            }
        } message: {
            Text((addErrorKey ?? "").localize())
        }
    }

    /// Removes surrounding spaces and trailing slashes from an entered base
    /// URL. If the whole template was pasted, the tile path is removed too.
    static func normalizedBaseUrl(_ input: String) -> String{
        var url = input.trim()
        if url.hasSuffix(tilePathTemplate){
            url.removeLast(tilePathTemplate.count)
        }
        while url.hasSuffix("/"){
            url.removeLast()
        }
        return url
    }

    /// Checks the entered URL and adds the new base map or overlay.
    /// Shows an alert if the name is missing or the server does not answer.
    func addSource(overlay: Bool){
        let displayName = (overlay ? newOverlaySourceName : newTileSourceName).trim()
        let baseUrl = Self.normalizedBaseUrl(overlay ? newOverlaySource : newTileSource)
        guard !displayName.isEmpty else {
            addErrorKey = "sourceNameMissing"
            return
        }
        guard !baseUrl.isEmpty, let testUrl = URL(string: baseUrl + "/0/0/0.png") else {
            addErrorKey = "sourceUrlInvalid"
            return
        }
        isChecking = true
        Task{
            let reachable = await MapSources.checkURL(testUrl)
            isChecking = false
            guard reachable else {
                addErrorKey = "sourceUrlInvalid"
                return
            }
            let tileSource = TileSource(name: mapSources.uniqueSourceName(for: displayName),
                                        displayName: displayName,
                                        templateUrl: baseUrl + Self.tilePathTemplate)
            if overlay{
                mapSources.addOverlaySource(tileSource)
                newOverlaySource = ""
                newOverlaySourceName = ""
            }
            else{
                mapSources.addTileSource(tileSource)
                newTileSource = ""
                newTileSourceName = ""
            }
        }
    }
}

#Preview {
    NavigationStack{
        EditMapSourcesView()
    }
}

