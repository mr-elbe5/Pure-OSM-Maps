# Pure OSM Maps

An iPhone and Apple Watch app that shows OpenStreetMap-based maps and records and manages GPS tracks.

## Features

- **Maps**: Shows raster tile maps from selectable sources. OpenStreetMap, Elbe5 Topo and OpenTopoMap are built in. You can add your own sources by entering a tile server URL.
- **Overlays**: Draws extra tile layers over the map, e.g. hiking trails from Waymarked Trails or Elbe5.
- **Offline use**: Caches tiles on the device. Tiles of the visible map area can be preloaded up to zoom level 16. Preloading is not available for the OpenStreetMap tile servers, because their [tile usage policy](https://operations.osmfoundation.org/policies/tiles/) forbids bulk downloading.
- **Location**: Shows the current position, direction and altitude, and the map can follow your location.
- **Search**: Searches for places with [Nominatim](https://nominatim.org/). It can also show the address and altitude of the map center.
- **Tracks**:
  - Records tracks, with settings for the minimum time and distance between trackpoints.
  - Imports tracks from GPX files and exports them as GPX files to a folder of your choice.
  - Lists saved tracks with distance, climb, descent, duration and a preview image.
  - Can rename a track, cut off its start or end, and delete it.
- **Routes**: A route is a track to follow, drawn in orange below the track being recorded (yellow).
  - Set a saved track as route from the track list, or import a GPX file as route.
  - Shows the route's distance, climb and descent; it can be hidden, shown again or unloaded.
  - The route is kept across app restarts.
- **Apple Watch**: A standalone map with zoom, location following, track recording and optional heart rate display.
  - Loads the route and the map sources from the iPhone on request (in the route screen and the map settings). The Watch asks, because the iPhone can't reliably reach the Watch app.
- **Languages**: English and German.

## Requirements

- Xcode with the iOS 27.2 and watchOS 27.2 SDKs
- iPhone with iOS 27.2 or later; Apple Watch with watchOS 27.2 or later (optional)

## Building

1. Open `Pure OSM Maps.xcodeproj` in Xcode.
2. Select your development team for both targets (`Pure OSM Maps` and `Pure OSM Maps Watch App`).
3. Build and run the `Pure OSM Maps` scheme on an iPhone or simulator.

The project has no third-party dependencies.

## Project Structure

| Folder | Content |
|---|---|
| `Common/` | Code shared by iOS and watchOS: map and tile loading (`Map/`), location (`Location/`), tracks and the route (`Track/`), search (`Search/`), settings and storage (`Data/`), extensions and shared views, and the String Catalogs |
| `Pure OSM Maps/` | The iOS app: main map screen, menus, status panel with route and recording controls, track list, settings, search, help, and the connection to the Watch |
| `Pure OSM Maps Watch App/` | The watchOS app: main map screen, settings, map settings, route and recording views, heart rate, and the connection to the iPhone |

Most types have documentation comments, which can be viewed with Xcode's Quick Help or built with *Product › Build Documentation*.

## Permissions

- **Location (when in use)**: Shows the current position.
- **Location (always)**: Needed to keep recording a track while the app is in the background.
- **Health (Watch)**: Reads the heart rate to show it on the map (optional).

## Map Data and Attribution

Map data © [OpenStreetMap](https://www.openstreetmap.org/copyright) contributors. Each tile source has its own terms of use and attribution requirements. Check them before adding a source.

## Author

Michael Rönnau, [elbe5.de](https://www.elbe5.de)
