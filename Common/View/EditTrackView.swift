/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

struct EditTrackView: View {
    
    @State var track: Track
    
    var body: some View {
        ScrollView {
            VStack(alignment: .leading) {
                HStack{
                    Text("name".localizeWithColon())
                    TextField("name", text: $track.name)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                        .border(.gray)
                }
                .padding(10)
                Spacer(minLength: 10)
            }
        }
        .padding(Statics.defaultPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .defaultNavStyle("editTrack".localize())
        .onDisappear {
            // persist edits when navigating back
            TrackList.shared.save()
        }
    }
}


