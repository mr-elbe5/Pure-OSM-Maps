/*
 Pure OSM Maps Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The help screen (iOS).
struct HelpView: View {
    
    @State var data = MapViewModel.shared
    
    var body: some View {
        ScrollView{
            VStack(alignment: .leading, spacing: 5){
                HeaderLine(text: "general")
                TextLine(text: "generalText")
                HeaderLine(text: "topMenu")
                IconTextLine(icon: "figure.walk", text: "tracksText")
                IconTextLine(icon: "magnifyingglass", text: "searchIcon")
                IconTextLine(icon: "map", text: "mapIcon")
                IconTextLine(icon: "gear", text: "settingsIcon")
                IconTextLine(icon: "info", text: "infoIcon")
                HeaderLine(text: "mapTop")
                IconTextLine(icon: "record.circle", text: "centerIcon")
                IconTextLine(icon: "circle.dotted.circle", text: "centerInfoIcon")
                HeaderLine(text: "rightMenu")
                IconTextLine(icon: "plus.circle", text: "zoomIn")
                IconTextLine(icon: "minus.circle", text: "zoomOut")
                IconTextLine(icon: "arrow.clockwise", text: "refreshMap")
                IconTextLine(icon: "circle.dotted.circle", text: "centerMarker")
                HeaderLine(text: "statusView")
                IconTextLine(icon: "safari", text: "compassIcon")
                IconTextLine(icon: "mountain.2.circle", text: "altitude")
                IconTextLine(icon: "figure.walk", text: "openRecording")
                IconTextLine(icon: "figure.stand", text: "openNotRecording")
                HeaderLine(text: "trackRecording")
                IconTextLine(icon: "figure.walk.departure", text: "startTrackIcon")
                IconTextLine(icon: "figure.walk.arrival", text: "stopTrackIcon")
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
