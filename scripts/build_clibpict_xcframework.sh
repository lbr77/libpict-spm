#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
BUILD_DIR="$ROOT_DIR/.build/prebuilt"
OUTPUT_DIR="$ROOT_DIR/.build/artifacts"
LIB_NAME="CLibPict"
XCFRAMEWORK="$OUTPUT_DIR/$LIB_NAME.xcframework"
ZIP_PATH="$OUTPUT_DIR/$LIB_NAME.xcframework.zip"

SOURCES=(
  "$ROOT_DIR/Sources/CLibPict/CLibPict.c"
  "$ROOT_DIR/Sources/CLibPict/NoUSBSupport.c"
)

INCLUDES=(
  "-I$ROOT_DIR/Sources/CLibPict/include"
  "-I$ROOT_DIR/vendor/libpict/src"
)

CFLAGS=(
  -fvisibility=hidden
  -O2
  -fPIC
  -std=c11
  -D_DARWIN_C_SOURCE
)

rm -rf "$BUILD_DIR" "$OUTPUT_DIR"
mkdir -p "$BUILD_DIR" "$OUTPUT_DIR"

build_slice() {
  local name="$1"
  local sdk="$2"
  local platform_min="$3"
  shift 3
  local archs=("$@")
  local sdk_path
  sdk_path="$(xcrun --sdk "$sdk" --show-sdk-path)"
  local slice_dir="$BUILD_DIR/$name"
  local libraries=()
  mkdir -p "$slice_dir/headers"
  cp -R "$ROOT_DIR/Sources/CLibPict/include/"* "$slice_dir/headers/"
  printf '#ifndef C_LIBPICT_H\n#define C_LIBPICT_H\n\n#include "libpict.h"\n#include "ptp.h"\n#include "cl_backend.h"\n#include "cl_bind.h"\n#include "cl_data.h"\n#include "cl_enum.h"\n#include "cl_ops.h"\n#include "cl_stuff.h"\n\n#endif\n' > "$slice_dir/headers/CLibPict.h"
  cp "$ROOT_DIR/vendor/libpict/src/libpict.h" "$slice_dir/headers/"
  cp "$ROOT_DIR/vendor/libpict/src/ptp.h" "$slice_dir/headers/"
  cp "$ROOT_DIR/vendor/libpict/src/cl_backend.h" "$slice_dir/headers/"
  cp "$ROOT_DIR/vendor/libpict/src/cl_bind.h" "$slice_dir/headers/"
  cp "$ROOT_DIR/vendor/libpict/src/cl_data.h" "$slice_dir/headers/"
  cp "$ROOT_DIR/vendor/libpict/src/cl_enum.h" "$slice_dir/headers/"
  cp "$ROOT_DIR/vendor/libpict/src/cl_ops.h" "$slice_dir/headers/"
  cp "$ROOT_DIR/vendor/libpict/src/cl_stuff.h" "$slice_dir/headers/"

  for arch in "${archs[@]}"; do
    local arch_dir="$slice_dir/$arch"
    mkdir -p "$arch_dir"
    local objects=()
    for source in "${SOURCES[@]}"; do
      local object="$arch_dir/$(basename "$source" .c).o"
      xcrun clang "${CFLAGS[@]}" "${INCLUDES[@]}" -arch "$arch" -isysroot "$sdk_path" "$platform_min" -c "$source" -o "$object"
      objects+=("$object")
    done
    local arch_lib="$arch_dir/lib$LIB_NAME.a"
    xcrun libtool -static -o "$arch_lib" "${objects[@]}"
    libraries+=("$arch_lib")
  done

  local lib_path="$slice_dir/lib$LIB_NAME.a"
  if [ "${#libraries[@]}" -eq 1 ]; then
    cp "${libraries[0]}" "$lib_path"
  else
    xcrun lipo -create "${libraries[@]}" -output "$lib_path"
  fi
}

build_slice "macos" macosx "-mmacosx-version-min=10.13" arm64 x86_64
build_slice "ios" iphoneos "-miphoneos-version-min=12.0" arm64
build_slice "ios-simulator" iphonesimulator "-mios-simulator-version-min=12.0" arm64 x86_64

xcodebuild -create-xcframework \
  -library "$BUILD_DIR/macos/lib$LIB_NAME.a" -headers "$BUILD_DIR/macos/headers" \
  -library "$BUILD_DIR/ios/lib$LIB_NAME.a" -headers "$BUILD_DIR/ios/headers" \
  -library "$BUILD_DIR/ios-simulator/lib$LIB_NAME.a" -headers "$BUILD_DIR/ios-simulator/headers" \
  -output "$XCFRAMEWORK"

(cd "$OUTPUT_DIR" && zip -qry "$ZIP_PATH" "$LIB_NAME.xcframework")
swift package compute-checksum "$ZIP_PATH" > "$OUTPUT_DIR/$LIB_NAME.xcframework.zip.checksum"

printf "artifact=%s\n" "$ZIP_PATH"
printf "checksum=%s\n" "$(cat "$OUTPUT_DIR/$LIB_NAME.xcframework.zip.checksum")"
