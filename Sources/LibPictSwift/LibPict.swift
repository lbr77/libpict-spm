import CLibPict
import Foundation

public struct PTPConnectionType: OptionSet, Sendable {
    public let rawValue: UInt32

    public init(rawValue: UInt32) {
        self.rawValue = rawValue
    }

    public static let ip = PTPConnectionType(rawValue: PTP_IP.rawValue)
    public static let ipUSB = PTPConnectionType(rawValue: PTP_IP_USB.rawValue)
    public static let usb = PTPConnectionType(rawValue: PTP_USB.rawValue)
}

public struct PTPCommand: Sendable, Equatable {
    public var code: UInt16
    public var parameters: [UInt32]

    public init(code: UInt16, parameters: [UInt32] = []) {
        precondition(parameters.count <= 5, "PTP commands accept at most 5 parameters")
        self.code = code
        self.parameters = parameters
    }

    var cCommand: CLibPict.PtpCommand {
        var command = CLibPict.PtpCommand()
        command.code = code
        command.param_length = UInt32(parameters.count)
        for index in parameters.indices {
            switch index {
            case 0: command.params.0 = parameters[index]
            case 1: command.params.1 = parameters[index]
            case 2: command.params.2 = parameters[index]
            case 3: command.params.3 = parameters[index]
            case 4: command.params.4 = parameters[index]
            default: preconditionFailure("PTP commands accept at most 5 parameters")
            }
        }
        return command
    }
}

public struct PTPDeviceInfo: Sendable, Equatable {
    public var standardVersion: UInt16
    public var vendorExtensionID: UInt32
    public var version: UInt16
    public var extensions: String
    public var functionalMode: UInt16
    public var operationsSupported: [UInt16]
    public var eventsSupported: [UInt16]
    public var propertiesSupported: [UInt16]
    public var captureFormats: [UInt16]
    public var playbackFormats: [UInt16]
    public var manufacturer: String
    public var model: String
    public var deviceVersion: String
    public var serialNumber: String

    init(_ info: CLibPict.PtpDeviceInfo) {
        standardVersion = info.standard_version
        vendorExtensionID = info.vendor_ext_id
        version = info.version
        extensions = withCString(info.extensions, capacity: 128)
        functionalMode = info.functional_mode
        operationsSupported = withUInt16Array(info.ops_supported, count: info.ops_supported_length)
        eventsSupported = withUInt16Array(info.events_supported, count: info.events_supported_length)
        propertiesSupported = withUInt16Array(info.props_supported, count: info.props_supported_length)
        captureFormats = withUInt16Array(info.capture_formats, count: info.capture_formats_length)
        playbackFormats = withUInt16Array(info.playback_formats, count: info.playback_formats_length)
        manufacturer = withCString(info.manufacturer, capacity: 128)
        model = withCString(info.model, capacity: 128)
        deviceVersion = withCString(info.device_version, capacity: 64)
        serialNumber = withCString(info.serial_number, capacity: 128)
    }
}

public struct PTPResponse: Sendable, Equatable {
    public var returnCode: Int32
    public var parameters: [UInt32]
    public var transactionID: Int32
    public var payload: Data
}

public struct PTPError: Error, Sendable, CustomStringConvertible, Equatable {
    public var code: Int32
    public var message: String

    public init(code: Int32) {
        self.code = code
        message = String(cString: ptp_perror(code))
    }

    public var description: String {
        "PTPError(code: \(code), message: \(message))"
    }
}

public final class PTPSession {
    private let runtime: UnsafeMutablePointer<CLibPict.PtpRuntime>
    private var isConnected = false
    private var isSessionOpen = false

    public init(connectionType: PTPConnectionType) {
        runtime = ptp_new(Int32(connectionType.rawValue))
    }

    deinit {
        if isSessionOpen {
            _ = ptp_close_session(runtime)
        }
        if isConnected {
            _ = ptp_device_close(runtime)
        }
        ptp_close(runtime)
    }

    public func connectUSB() throws {
        try check(ptp_device_connect(runtime))
        isConnected = true
    }

    public func connectIP(host: String, port: Int32 = 15740, extraTimeout: Int32 = 0) throws {
        try host.withCString { pointer in
            try check(ptpip_connect(runtime, pointer, port, extraTimeout))
        }
        isConnected = true
    }

    public func closeDevice() throws {
        try check(ptp_device_close(runtime))
        isConnected = false
    }

    public func openSession() throws {
        try check(ptp_open_session(runtime))
        isSessionOpen = true
    }

    public func closeSession() throws {
        try check(ptp_close_session(runtime))
        isSessionOpen = false
    }

    public func deviceInfo() throws -> PTPDeviceInfo {
        var info = CLibPict.PtpDeviceInfo()
        try check(ptp_get_device_info(runtime, &info))
        return PTPDeviceInfo(info)
    }

    public func send(_ command: PTPCommand) throws -> PTPResponse {
        var cCommand = command.cCommand
        try check(ptp_send(runtime, &cCommand))
        return response()
    }

    public func send(_ command: PTPCommand, data: Data) throws -> PTPResponse {
        var cCommand = command.cCommand
        try data.withUnsafeBytes { buffer in
            try check(ptp_send_data(runtime, &cCommand, buffer.baseAddress, UInt32(buffer.count)))
        }
        return response()
    }

    public func response() -> PTPResponse {
        let parameterCount = ptp_get_param_length(runtime)
        let parameters = (0..<parameterCount).map { index in
            ptp_get_param(runtime, Int32(index))
        }
        let payloadPointer = ptp_get_payload(runtime)
        let payloadLength = Int(ptp_get_payload_length(runtime))
        let payload = Data(bytes: payloadPointer!, count: payloadLength)

        return PTPResponse(
            returnCode: ptp_get_return_code(runtime),
            parameters: parameters,
            transactionID: ptp_get_last_transaction_id(runtime),
            payload: payload
        )
    }

    private func check(_ code: Int32) throws {
        if code != PTP_OK.rawValue {
            throw PTPError(code: code)
        }
    }
}

private func withCString<C>(_ tuple: C, capacity: Int) -> String {
    withUnsafeBytes(of: tuple) { bytes in
        let rawBuffer = bytes.prefix(capacity)
        let endIndex = rawBuffer.firstIndex(of: 0) ?? rawBuffer.endIndex
        return String(decoding: rawBuffer[..<endIndex], as: UTF8.self)
    }
}

private func withUInt16Array<C>(_ tuple: C, count: Int32) -> [UInt16] {
    withUnsafeBytes(of: tuple) { bytes in
        let boundedCount = min(Int(count), bytes.count / MemoryLayout<UInt16>.stride)
        return bytes.bindMemory(to: UInt16.self).prefix(boundedCount).map { $0 }
    }
}
