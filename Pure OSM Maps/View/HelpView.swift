/*
 Pure OSM Maps Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The help screen (iOS), with texts from the `Help` String Catalog.
///
/// It explains the difference between tracks and routes, and each screen
/// area with its icons in the order they appear: top menu, map, right menu,
/// status view (with the route and recording rows), track list, and the
/// Apple Watch app.
struct HelpView: View {

    var body: some View {
        ScrollView{
            VStack(alignment: .leading, spacing: 5){
                HeaderLine(text: "general")
                TextLine(text: "generalText")
                HeaderLine(text: "tracksAndRoutes")
                TextLine(text: "tracksAndRoutesText")
                HeaderLine(text: "topMenu")
                IconTextLine(icon: "magnifyingglass", text: "searchIcon")
                IconTextLine(icon: "figure.walk", text: "trackListIcon")
                IconTextLine(icon: "map", text: "mapIcon")
                IconTextLine(icon: "gear", text: "settingsIcon")
                IconTextLine(icon: "info", text: "infoIcon")
                HeaderLine(text: "mapTop")
                TextLine(text: "mapText")
                IconTextLine(icon: "record.circle", text: "centerIcon")
                IconTextLine(icon: "circle.dotted.circle", text: "centerInfoIcon")
                HeaderLine(text: "rightMenu")
                IconTextLine(icon: "plus.circle", text: "zoomIn")
                IconTextLine(icon: "minus.circle", text: "zoomOut")
                IconTextLine(icon: "arrow.clockwise", text: "refreshMap")
                IconTextLine(icon: "circle.dotted.circle", text: "centerMarker")
                HeaderLine(text: "statusView")
                TextLine(text: "statusViewText")
                IconTextLine(icon: "safari", text: "compassIcon")
                IconTextLine(icon: "mountain.2.circle", text: "altitude")
                IconTextLine(icon: "point.topleft.down.to.point.bottomright.curvepath", text: "openRoute")
                IconTextLine(icon: "figure.stand", text: "openNotRecording")
                IconTextLine(icon: "figure.walk", text: "openRecording")
                HeaderLine(text: "routeRow")
                TextLine(text: "routeRowText")
                IconTextLine(icon: "arrow.right", text: "routeDistance")
                IconTextLine(icon: "arrow.up", text: "routeUpHill")
                IconTextLine(icon: "arrow.down", text: "routeDownHill")
                IconTextLine(icon: "eye.circle", text: "showRouteIcon")
                IconTextLine(icon: "eye.slash.circle", text: "hideRouteIcon")
                IconTextLine(icon: "trash", text: "unloadRouteIcon")
                IconTextLine(icon: "square.and.arrow.down", text: "importRouteIcon")
                HeaderLine(text: "trackRecording")
                TextLine(text: "trackRecordingText")
                HeaderLine(text: "trackList")
                TextLine(text: "trackListText")
                IconTextLine(icon: "square.and.arrow.down", text: "importTrackIcon")
                IconTextLine(icon: "map", text: "useAsRouteIcon")
                IconTextLine(icon: "pencil", text: "editTrackIcon")
                IconTextLine(icon: "square.and.arrow.up", text: "exportTrackIcon")
                IconTextLine(icon: "trash", text: "deleteTrackIcon")
                HeaderLine(text: "appleWatch")
                TextLine(text: "watchText")
                IconTextLine(icon: "plus.circle", text: "zoomIn")
                IconTextLine(icon: "minus.circle", text: "zoomOut")
                IconTextLine(icon: "record.circle", text: "watchCenterIcon")
                IconTextLine(icon: "gear", text: "watchSettingsIcon")
                IconTextLine(icon: "map", text: "watchMapIcon")
                IconTextLine(icon: "point.topleft.down.to.point.bottomright.curvepath", text: "watchRouteIcon")
                IconTextLine(icon: "figure.walk", text: "watchTrackIcon")
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .navigationTitle("help".localize(table: "Help"))
        .navigationBarTitleDisplayMode(.automatic)
    }
    
    struct HeaderLine: View{
        
        var text: String
        var body: some View {
            HStack(alignment: .top){
                Text(text.localize(table: "Help")).font(Font.headline)
                Spacer()
            }
            .padding(.leading, 10)
        }
    }
    
    struct TextLine: View{
        
        var text: String
        var body: some View {
            HStack(alignment: .top){
                Text(text.localize(table: "Help"))
                Spacer()
            }
            .padding(10)
        }
    }
    
    struct IconTextLine: View{
        
        var icon: String
        var text: String
        var body: some View {
            HStack(alignment: .top){
                Image(systemName: icon)
                    // same width for all icons, so the texts line up
                    .frame(width: 24)
                Text(text.localize(table: "Help"))
                Spacer()
            }
            .padding(10)
        }
    }
}
    
#Preview {
    NavigationStack{
        HelpView()
    }
}
