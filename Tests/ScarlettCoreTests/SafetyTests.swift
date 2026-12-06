import XCTest
@testable import ScarlettCore

final class SafetyTests: XCTestCase {
    func testNewHandleBlocksWritesBeforeTheOperationRuns() {
        let access = USBWriteAccess()
        var called = false
        XCTAssertThrowsError(try access.withWriteAccess { called = true })
        XCTAssertFalse(called, "A blocked transfer must never reach USB")
    }

    func testLockingAgainBlocksPreviouslyPermittedWrites() throws {
        let access = USBWriteAccess()
        access.setEnabled(true)
        XCTAssertEqual(try access.withWriteAccess { 42 }, 42)
        access.setEnabled(false)
        var called = false
        XCTAssertThrowsError(try access.withWriteAccess { called = true })
        XCTAssertFalse(called)
    }

    func testFailedWriteReleasesTheGate() throws {
        enum Failure: Error { case expected }
        let access = USBWriteAccess()
        access.setEnabled(true)
        XCTAssertThrowsError(try access.withWriteAccess { throw Failure.expected })
        XCTAssertEqual(try access.withWriteAccess { 7 }, 7)
        access.setEnabled(false)
        XCTAssertThrowsError(try access.withWriteAccess { 8 })
    }

    func testInvalidGainValuesCannotCrashOrProduceFullVolume() {
        for value in [Double.nan, .infinity, -.infinity] {
            XCTAssertEqual(gainBytes(db: value), [0x00, 0x80])
            XCTAssertEqual(attenuationBytes(db: value), [0x00, 0x80])
        }
        XCTAssertEqual(gainBytes(db: .greatestFiniteMagnitude), [0x00, 0x06])
        XCTAssertEqual(gainBytes(db: -.greatestFiniteMagnitude), [0x00, 0x80])
        XCTAssertEqual(gainBytes(db: -12), [0x00, 0xf4])
        XCTAssertEqual(attenuationBytes(db: -12), [0x00, 0xf4])
    }
}
