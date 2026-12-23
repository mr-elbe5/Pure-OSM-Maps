/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// Shows the GPS accuracy as four dots, like a signal indicator.
///
/// From left to right, a dot is blue if the horizontal accuracy is better than
/// 100, 50, 20 and 10 meters.
///
/// - Note: ``LocationStatus`` is not observable, so the dots only update when
///   the view is redrawn for another reason.
struct AccuracyView: View {
    
    @State var locationStatus = LocationStatus.shared
    
    var body: some View {
        HStack(spacing: 3){
            Circle()
                .fill(locationStatus.accuracy < LocationDistance.extraWide.distance ? .blue :.white)
                .frame(width: 10, height: 10)
            Circle()
                .fill(locationStatus.accuracy < LocationDistance.wide.distance ? .blue :.white)
                .frame(width: 10, height: 10)
            Circle()
                .fill(locationStatus.accuracy < LocationDistance.medium.distance ? .blue :.white)
                .frame(width: 10, height: 10)
            Circle()
                .fill(locationStatus.accuracy < LocationDistance.tight.distance ? .blue :.white)
                .frame(width: 10, height: 10)
        }
        .frame(width: 50, height: 10)
    }
    
}

#Preview {
    AccuracyView()
}
