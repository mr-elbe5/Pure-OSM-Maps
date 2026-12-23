/*
 Pure OSM Maps
 Display and use of OSM maps
 Copyright: Michael Rönnau mr@elbe5.de
 */

import Foundation

/// Base class for an `Operation` whose work finishes asynchronously, so that
/// an `OperationQueue` can limit how many run at once.
///
/// Subclasses override ``startExecution()``, start their async work there,
/// and set ``state`` to `.isFinished` when done. Otherwise the operation never
/// finishes and blocks its slot in the queue.
///
/// - Note: ``state`` is not protected by a lock. Setting it from different
///   threads at the same time is not safe.
class AsyncOperation : Operation, @unchecked Sendable{

    /// The operation's state. The raw values are the KVO key paths that
    /// `OperationQueue` observes.
    enum State: String {
        case isReady
        case isExecuting
        case isFinished
    }

    /// The current state. Changing it sends the KVO notifications that
    /// `OperationQueue` relies on.
    var state: State = .isReady {
        willSet(newValue) {
            willChangeValue(forKey: state.rawValue)
            willChangeValue(forKey: newValue.rawValue)
        }
        didSet {
            didChangeValue(forKey: oldValue.rawValue)
            didChangeValue(forKey: state.rawValue)
        }
    }
    
    override var isExecuting: Bool { state == .isExecuting }
    
    /// `true` when finished, or when cancelled and not running.
    override var isFinished: Bool {
        if isCancelled && state != .isExecuting { return true }
        return state == .isFinished
    }
    
    override var isAsynchronous: Bool { true }
    
    /// Called by the queue. Does nothing if cancelled, otherwise sets the state
    /// to `.isExecuting` and calls ``startExecution()``.
    override func start() {
        guard !isCancelled else { return }
        state = .isExecuting
        startExecution()
    }
    
    /// Override to start the work. Set ``state`` to `.isFinished` when done.
    func startExecution(){
        // override this
    }
    
}
