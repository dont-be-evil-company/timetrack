#!/usr/bin/env bash

# Exit immediately if a command exits with a non-zero status.
set -euo pipefail

IMAGEMAGICK_FOUND=false
IMAGEMAGICK_VERSION="nok"

# Newer versions of ImageMagick use the 'magick' command
if command -v magick &> /dev/null
then
  IMAGEMAGICK_FOUND=true
  IMAGEMAGICK_VERSION="ok"
else
  # Older versions of ImageMagick use the 'convert' command
  if command -v convert &> /dev/null
  then
    IMAGEMAGICK_FOUND=true
    IMAGEMAGICK_VERSION="nok"
  fi
fi

# Check if ImageMagick is found
if ! $IMAGEMAGICK_FOUND
then
    echo "ImageMagick could not be found, please install it to proceed."
    exit 1
fi

# Check if Node.js is installed
if ! command -v node &> /dev/null
then
    echo "Node.js could not be found, please install it to proceed."
    exit 1
fi

# Check if pnpm is installed
if ! command -v pnpm &> /dev/null
then
    echo "pnpm could not be found, please install it to proceed."
    exit 1
fi

# create favicons if they do not exist
if [ ! -f ./web/static/favicon.ico ] || [ ! -f ./web/static/favicon.png ]; then
  if [ "$IMAGEMAGICK_VERSION" = "ok" ]; then
    magick convert ./build/icon.png -resize 64x64 ./web/static/favicon.ico || exit 1
    magick convert ./build/icon.png -resize 256x256 ./web/static/favicon.png || exit 1
  else
    convert ./build/icon.png -resize 64x64 ./web/static/favicon.ico || exit 1
    convert ./build/icon.png -resize 256x256 ./web/static/favicon.png || exit 1
  fi
fi

# copy logos if they do not exist
if [ ! -f ./web/static/logo.png ] || [ ! -f ./web/static/logo.svg ]; then
  cp -p ./build/icon.png ./web/static/logo.png || exit 1
  cp -p ./build/icon.svg ./web/static/logo.svg || exit 1
fi

# copy/sync assets from root (screenshots, etc.) to web static
if [ -d ./assets ]; then
  if [ -d ./web/static/assets ]; then
    rm -rf ./web/static/assets || exit 1
  fi
  cp -pr ./assets ./web/static/ || exit 1
fi

# copy config.schema.json to web static
cp -p ./config.schema.json ./web/static/ || exit 1

# build web
cd web || exit 1
pnpm install --frozen-lockfile || exit 1
