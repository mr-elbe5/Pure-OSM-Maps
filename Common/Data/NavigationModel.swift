/*
 OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// Value-based navigation targets. Pushing these (instead of using
/// `NavigationLink(destination:)`) keeps `NavigationModel.path` in sync,
/// which is required for `popToRoot()` to work.
enum NavigationDestination: Hashable {
    case settings
    case mapSettings
    case preload
#if os(watchOS)
    case trackStatus
#else
    case trackList
    case search
    case help
#endif

    @ViewBuilder var view: some View {
        switch self {
        case .settings: SettingsView()
        case .mapSettings: MapSettingsView()
        case .preload: PreloadView()
#if os(watchOS)
        case .trackStatus: TrackStatusView()
#else
        case .trackList: TrackListView()
        case .search: SearchView()
        case .help: HelpView()
#endif
        }
    }
}

@Observable class NavigationModel {

    static var shared = NavigationModel()

    var path = NavigationPath()

    func popToRoot() {
        path.removeLast(path.count)
    }

}
