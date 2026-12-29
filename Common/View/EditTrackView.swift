/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import SwiftUI

/// Edits a saved track.
///
/// The name can be changed on all platforms. On iOS the view also shows the
/// distance, duration and preview image. Tapping the preview marks the
/// nearest trackpoint; the track can then be cut before or after it (after a
/// confirmation, because removed points can't be restored). If the track is
/// shown on the map, the map is updated too. The track list is saved after
/// each cut and when the view disappears.
struct EditTrackView: View {

    @State var track: Track
#if !os(watchOS)
    /// The index of the trackpoint marked by tapping the preview.
    @State private var markedIndex: Int? = nil
    /// The pending cut direction while the confirmation dialog is shown.
    @State private var pendingCutBefore: Bool? = nil
    /// `true` while the preview is being rendered again after a cut.
    @State private var isUpdatingPreview = false
#endif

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
#if !os(watchOS)
                trackDataSection
                    .padding(.horizontal, 10)
                previewSection
                    .padding(10)
#endif
                Spacer(minLength: 10)
            }
        }
        .padding(Statics.defaultPadding)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .defaultNavStyle("editTrack".localize())
#if !os(watchOS)
        .onAppear {
            track.assertPreview()
        }
        .confirmationDialog("cutTrackpointsConfirm".localize(),
                            isPresented: Binding(get: { pendingCutBefore != nil },
                                                 set: { if !$0 { pendingCutBefore = nil } }),
                            titleVisibility: .visible) {
            if let before = pendingCutBefore {
                Button((before ? "cutBefore" : "cutAfter").localize(), role: .destructive) {
                    cut(before: before)
                }
            }
        }
#endif
        .onDisappear {
            // persist edits when navigating back
            TrackList.shared.save()
        }
    }

#if !os(watchOS)

    /// Distance and duration, updated after a cut.
    private var trackDataSection: some View {
        VStack(alignment: .leading) {
            HStack {
                Text("distance".localizeWithColon())
                Text("\(Int(track.distance)) m")
            }
            HStack {
                Text("duration".localizeWithColon())
                Text(track.durationString)
            }
        }
    }

    /// The preview image with the marked trackpoint and the cut buttons.
    private var previewSection: some View {
        VStack(alignment: .leading) {
            Text("tapToMarkTrackpoint".localize())
                .font(.footnote)
            if !isUpdatingPreview, let image = track.getPreview(),
               let geometry = PreviewGeometry(trackpoints: track.trackpoints) {
                GeometryReader { proxy in
                    // factors from image pixels to view points, per axis, so the
                    // marker follows the displayed image even if it is not exactly square
                    let scaleX = proxy.size.width / geometry.size.width
                    let scaleY = proxy.size.height / geometry.size.height
                    Image(uiImage: image)
                        .resizable()
                        .frame(width: proxy.size.width, height: proxy.size.height)
                        .overlay(alignment: .topLeading) {
                            if let idx = markedIndex, track.trackpoints.indices.contains(idx) {
                                let point = geometry.imagePoint(track.trackpoints[idx].coordinate)
                                let markerSize: CGFloat = 14
                                // shift by half the marker size so its center is on the trackpoint
                                Circle()
                                    .fill(.red)
                                    .stroke(.white, lineWidth: 2)
                                    .frame(width: markerSize, height: markerSize)
                                    .offset(x: point.x * scaleX - markerSize / 2,
                                            y: point.y * scaleY - markerSize / 2)
                                    .allowsHitTesting(false)
                            }
                        }
                        .contentShape(Rectangle())
                        .onTapGesture { location in
                            let imagePoint = CGPoint(x: location.x / scaleX, y: location.y / scaleY)
                            markedIndex = geometry.nearestTrackpointIndex(to: imagePoint, in: track.trackpoints)
                        }
                }
                .aspectRatio(1, contentMode: .fit)
            } else {
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 200)
            }
            if let idx = markedIndex {
                // only an inner point can be cut at, so at least two points remain
                let canCut = !isUpdatingPreview && idx >= 1 && idx <= track.trackpoints.count - 2
                HStack {
                    Button("cutBefore".localize()) {
                        pendingCutBefore = true
                    }
                    .disabled(!canCut)
                    Spacer()
                    // removes the marker and hides the buttons
                    Button("cancel".localize()) {
                        markedIndex = nil
                    }
                    Spacer()
                    Button("cutAfter".localize()) {
                        pendingCutBefore = false
                    }
                    .disabled(!canCut)
                }
                .buttonStyle(.bordered)
            }
        }
    }

    /// Cuts the trackpoints before or after the marked point, saves the track
    /// and renders a new preview.
    private func cut(before: Bool) {
        guard let idx = markedIndex else { return }
        // the route holds a copy of the points, so check whether it was set from this track
        let preparedRoute = PreparedRoute.shared
        let isPreparedRoute = !track.trackpoints.isEmpty
            && preparedRoute.trackpoints.count == track.trackpoints.count
            && preparedRoute.trackpoints.first === track.trackpoints.first
        guard track.cutTrackpoints(at: idx, before: before) else { return }
        markedIndex = nil
        if isPreparedRoute {
            preparedRoute.setTrack(track)
        }
        TrackList.shared.save()
        isUpdatingPreview = true
        Task {
            await track.recreatePreview()
            isUpdatingPreview = false
        }
    }

#endif
}


