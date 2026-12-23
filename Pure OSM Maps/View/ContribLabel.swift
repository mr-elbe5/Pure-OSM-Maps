/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// The attribution line at the bottom of the iOS map: "© OpenStreetMap
/// contributors, elbe5". Both names are links that open the OpenStreetMap
/// copyright page and the elbe5 website in the browser.
///
/// The OpenStreetMap license requires this attribution wherever map tiles
/// are shown.
struct ContribLabel: View{
    
    var body: some View {
        HStack{
            Spacer()
            Text("© ")
            Button("OpenStreetMap"){
                UIApplication.shared.open(URL(string: "https://www.openstreetmap.org/copyright")!)
            }
            .foregroundColor(.blue)
            .buttonStyle(.plain)
            Text(" contributors,")
            Button("elbe5"){
                UIApplication.shared.open(URL(string: "https://www.elbe5.de")!)
            }
            .foregroundColor(.blue)
            .buttonStyle(.plain)
        }
        .frame(maxWidth: .infinity)
        .fixedSize(horizontal: false, vertical: true)
        .padding(.trailing, 10)
        .background(Color(red: 0.949, green: 0.949, blue: 0.97, opacity: 0.5))
        .cornerRadius(5)
    }
}

#Preview {
    NavigationStack(){
        MainView()
    }
}
