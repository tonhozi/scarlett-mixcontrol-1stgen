import Foundation

/// Every device handle starts read-only. The lock covers the whole write,
/// so locking controls also prevents queued transfers from changing hardware.
public final class USBWriteAccess: @unchecked Sendable {
    private let lock = NSLock()
    private var enabled = false

    public init() {}

    public func setEnabled(_ enabled: Bool) {
        lock.lock()
        defer { lock.unlock() }
        self.enabled = enabled
    }

    public func withWriteAccess<T>(_ operation: () throws -> T) throws -> T {
        lock.lock()
        defer { lock.unlock() }
        guard enabled else {
            throw ScarlettError.invalidArgument("hardware controls are locked (read-only mode)")
        }
        return try operation()
    }
}
