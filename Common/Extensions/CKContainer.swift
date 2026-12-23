/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import CloudKit

/// CloudKit configuration: the app's container (`iCloud.OSMMaps`), record
/// zone and private database, and an account status check. Not used by the
/// app yet.
extension CKContainer{
    
    static var osmMapsContainerName = "iCloud.OSMMaps"
    static var zoneName = "osmzone"
    static var zoneID = CKRecordZone.ID(zoneName: zoneName)
    
    static var container = CKContainer(identifier: osmMapsContainerName)
    static var privateDatabase = container.privateCloudDatabase
    
    static func isConnected() async throws -> Bool{
        let status = try await container.accountStatus()
        print("iCloud account status = \(status == .available ? "connected" : "disconnected")")
        return status == .available
    }
    
}
