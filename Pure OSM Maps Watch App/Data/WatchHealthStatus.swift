/*
 Pure OSM Maps (Watch)
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation
import HealthKit

/// Reads the user's heart rate from HealthKit, for display on the Watch.
///
/// Uses an `HKAnchoredObjectQuery` that keeps running and reports new heart
/// rate samples. Only samples that end after the app started are used.
///
/// - Note: Without an active workout session, watchOS records heart rate only
///   every few minutes, so ``heartRate`` updates rarely.
@Observable class WatchHealthStatus: NSObject {

    /// The app-wide health status.
    static var shared = WatchHealthStatus()

    /// Whether the heart rate query is running.
    var isMonitoring = false
    /// The latest heart rate in beats per minute, or `0` before the first sample.
    var heartRate: Double = 0.0

    private var healthStore: HKHealthStore?
    private let heartRateQuantityType = HKObjectType.quantityType(forIdentifier: .heartRate)
    /// Samples ending before this time are ignored.
    private let appStartTime: Date

    override init() {
        self.appStartTime = Date()
        super.init()
    }

    /// Asks for read access to heart rate data and starts the query.
    /// Called at app launch.
    ///
    /// - Note: The query starts without an anchor, so the first result
    ///   contains *all* stored heart rate samples, which are then filtered.
    ///   `success` from `requestAuthorization` only means the request was
    ///   handled, not that access was granted. ``isMonitoring`` is set on a
    ///   background queue.
    func startMonitoring(){
        isMonitoring = false
        if HKHealthStore.isHealthDataAvailable() {
            healthStore = HKHealthStore()
            guard let heartRateQuantityType = self.heartRateQuantityType else { return}
            healthStore?.requestAuthorization(toShare: nil, read: [heartRateQuantityType]) { success, error in
                if success {
                    guard let heartRateQuantityType = self.heartRateQuantityType else { return }
                    let query = HKAnchoredObjectQuery(
                        type: heartRateQuantityType,
                        predicate: nil,
                        anchor: nil,
                        limit: HKObjectQueryNoLimit) { (query, samples, deletedObjects, newAnchor, error) in
                            guard let samples = samples as? [HKQuantitySample] else { return }
                            self.process(samples: samples)
                        }
                    self.isMonitoring = true
                    query.updateHandler = { (query, samples, deletedObjects, newAnchor, error) in
                        guard let samples = samples as? [HKQuantitySample] else { return }
                        self.process(samples: samples)
                    }
                    
                    self.healthStore?.execute(query)
                }
            }
        }
    }
    
    /// Sets ``heartRate`` (on the main queue) from samples newer than the app
    /// start. With several samples, the last one in the array wins.
    private func process(samples: [HKQuantitySample]) {
        //print("process heart rate")
        for sample in samples {
            if sample.endDate > appStartTime {
                let heartRateUnit = HKUnit.count().unitDivided(by: HKUnit.minute())
                let heartRate = sample.quantity.doubleValue(for: heartRateUnit)
                
                DispatchQueue.main.async {
                    self.heartRate = heartRate
                }
            }
        }
    }
}
