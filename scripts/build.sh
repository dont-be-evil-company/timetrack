#!/usr/bin/env bash

if [ -z "$VERSION" ]; then echo "Error: VERSION is not set"; exit 1; fi
if [ -z "$PLATFORM" ]; then echo "Error: PLATFORM is not set"; exit 1; fi

build_windows() {
  pnpm run build && pnpm exec electron-builder --win --publish never
}

build_linux() {
  pnpm run build && pnpm exec electron-builder --linux --publish never
}

build_macos() {
  pnpm run build && pnpm exec electron-builder --mac --publish never
}

case $PLATFORM in
  "linux")
    build_linux
    ;;
  "macos")
    build_macos
    ;;
  "windows")
    build_windows
    ;;
  *)
    echo "Error: PLATFORM $PLATFORM is not supported"
    exit 1
    ;;
esac
