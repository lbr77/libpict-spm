import CLibPict
@testable import LibPictSwift
import XCTest

final class LibPictSwiftTests: XCTestCase {
    func testCommandBridgesParameters() {
        let command = PTPCommand(code: 0x1234, parameters: [1, 2, 3, 4, 5]).cCommand

        XCTAssertEqual(command.code, 0x1234)
        XCTAssertEqual(command.param_length, 5)
        XCTAssertEqual(command.params.0, 1)
        XCTAssertEqual(command.params.1, 2)
        XCTAssertEqual(command.params.2, 3)
        XCTAssertEqual(command.params.3, 4)
        XCTAssertEqual(command.params.4, 5)
    }

    func testErrorUsesLibPictMessage() {
        XCTAssertEqual(PTPError(code: PTP_NO_DEVICE.rawValue).message, "No device found")
    }
}
