# LibPictSwift

Swift Package Manager wrapper for [petabyt/libpict](https://github.com/petabyt/libpict).

`CLibPict` is released as a prebuilt XCFramework. `LibPictSwift` owns `PtpRuntime` lifetime and exposes a small Swift API for connecting, opening sessions, reading device info, and sending raw PTP commands.

## Usage

```swift
import LibPictSwift

let session = PTPSession(connectionType: .ip)
try session.connectIP(host: "192.168.1.2")
try session.openSession()

let info = try session.deviceInfo()
print(info.manufacturer, info.model)

let response = try session.send(PTPCommand(code: 0x1001))
print(response.returnCode)

try session.closeSession()
try session.closeDevice()
```

## Backend Notes

The package currently compiles the PTP/IP backend and `libpict`'s `no_usb` backend. USB support in upstream `libpict` depends on `libusb`; adding it to this package requires replacing `no_usb.c` with `libusb.c` and linking an available `libusb-1.0` installation.

## Prebuilt Release

This repository follows the same binary-target release shape as `wcdb-spm-prebuilt`: release tags contain a `Package.swift` generated from `Package.swift.template`, and the release uploads `CLibPict.xcframework.zip` plus its SwiftPM checksum.

Run the GitHub Actions workflow `Prebuild CLibPict`. Leaving the tag input empty publishes to `latest`; entering a value such as `0.1.0` publishes that tag. The workflow validates the source package, builds macOS, iOS, and iOS Simulator slices, generates the binary manifest, tags that manifest commit, and uploads the XCFramework zip as a release asset.

SPM can consume the moving prebuilt package through the `latest` branch/tag reference during development:

```swift
.package(url: "https://github.com/<owner>/<repo>", branch: "latest")
```

For stable dependency resolution, publish a versioned tag and depend on that version.

For local artifact validation:

```sh
scripts/build_clibpict_xcframework.sh
```
