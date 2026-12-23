/*
 OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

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
        .fixedSize()
        .background(Color(red: 0.949, green: 0.949, blue: 0.97, opacity: 0.5))
        .cornerRadius(5)
    }
}
