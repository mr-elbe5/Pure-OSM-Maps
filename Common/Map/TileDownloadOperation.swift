/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation

/// Receives the result of a ``TileDownloadOperation``.
///
/// Both methods are called on the main queue.
protocol DownloadDelegate {
    /// The tile was downloaded.
    func downloadSucceeded()
    /// The tile could not be downloaded.
    func downloadWithError()
}

/// An operation that downloads a single tile, used for preloading.
///
/// ``MapPreloader`` adds one operation per missing tile to an `OperationQueue`
/// that limits how many downloads run at the same time.
/// The download uses ``TileProvider/fetch(request:tries:)``, which includes
/// retries, and the tile is then saved to the cache at ``MapTile/fileUrl``.
class TileDownloadOperation : AsyncOperation, @unchecked Sendable {

    /// The tile to download.
    var tile : MapTile
    /// Gets notified when the download finishes.
    var delegate : DownloadDelegate? = nil

    init(tile: MapTile) {
        self.tile = tile
        super.init()
    }

    /// Starts the download in a task, saves the tile to the cache, notifies the
    /// delegate on the main queue, and then marks the operation as finished.
    /// If the operation was cancelled meanwhile, a downloaded tile is still
    /// saved, but the delegate is not notified.
    override func startExecution(){
        //debug("TileDownloadOperation starting download of \(tile.shortDescription)")
        Task{
            let request = URLRequest(url: tile.tileUrl, cachePolicy: .reloadIgnoringCacheData, timeoutInterval: 20.0)
            let data = await TileProvider.shared.fetch(request: request)
            // a cancelled download no longer reports, so it can't change the counts of a new one
            if isCancelled{
                if let data{
                    TileProvider.shared.saveFile(data: data, fileUrl: tile.fileUrl)
                }
                self.state = .isFinished
                return
            }
            if let data {
                // store the tile so it is available offline
                TileProvider.shared.saveFile(data: data, fileUrl: tile.fileUrl)
                DispatchQueue.main.async { [self] in
                    delegate?.downloadSucceeded()
                }
            }
            else{
                DispatchQueue.main.async { [self] in
                    print("TileDownloadOperation loading \(tile.shortDescription)")
                    delegate?.downloadWithError()
                }
            }
            self.state = .isFinished
        }
    }
}


