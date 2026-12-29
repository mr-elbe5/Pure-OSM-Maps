/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The screens that can be pushed onto the navigation stack.
///
/// To open one, append it to ``NavigationModel/path``. The app's
/// `NavigationStack` shows it with ``view``. Some screens exist only on one
/// platform.
enum NavigationDestination: Hashable {
    /// General settings.
    case settings
    /// Tile source and overlay settings.
    case mapSettings
    /// Preloading tiles for offline use.
    case preload
#if os(watchOS)
    /// Track recording controls (Watch).
    case trackStatus
    case routeStatus
#else
    /// Saved tracks.
    case trackList
    case editTrack(Track)
    case editMapSources
    /// Place search
    case search
    /// Help.
    case help
#endif

    /// The view for this destination.
    @ViewBuilder var view: some View {
        switch self {
        case .settings: SettingsView()
        case .mapSettings: MapSettingsView()
        case .preload: PreloadView()
#if os(watchOS)
        case .trackStatus: TrackStatusView()
        case .routeStatus: RouteStatusView()
#else
        case .trackList: TrackListView()
        case .editTrack(let track): EditTrackView(track: track)
        case .editMapSources: EditMapSourcesView()
        case .search: SearchView()
        case .help: HelpView()
#endif
        }
    }
}

/// The app's navigation state: the stack of screens shown over the main map.
@Observable class NavigationModel {

    /// The app-wide navigation state, bound to the app's `NavigationStack`.
    static var shared = NavigationModel()

    /// The pushed ``NavigationDestination`` values.
    var path = NavigationPath()

    /// Closes all pushed screens and returns to the map.
    func popToRoot() {
        path.removeLast(path.count)
    }

}
