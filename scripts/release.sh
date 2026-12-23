#!/usr/bin/env bash

set -euo pipefail

if [ -z "${VERSION:-}" ]; then echo "Error: VERSION is not set"; exit 1; fi
if [ -z "${PLATFORM:-}" ]; then echo "Error: PLATFORM is not set"; exit 1; fi

BIN_NAME="timetrack"
RELEASE_ACTION="create"
GH_TAG="v$VERSION"
FILES=()

LINUX_FILES=(
  "dist/${BIN_NAME}_amd64.deb"
  "dist/${BIN_NAME}_x86_64.AppImage"
)

WINDOWS_FILES=(
  "dist/${BIN_NAME}-setup_x64.exe"
)

MACOS_FILES=(
  "dist/${BIN_NAME}_x64.dmg"
  "dist/${BIN_NAME}_arm64.dmg"
)

ALL_FILES=(
  "${LINUX_FILES[@]}"
  "${WINDOWS_FILES[@]}"
  "${MACOS_FILES[@]}"
)

set_release_action() {
  if gh release view "$GH_TAG" --json id --jq .id > /dev/null 2>&1; then
    echo "Release $GH_TAG already exists, updating it"
    RELEASE_ACTION="edit"
  else
    echo "Release $GH_TAG does not exist, creating it"
    RELEASE_ACTION="create"
  fi
}

check_files_exist() {
  files=()
  for file in "${FILES[@]}"; do
    if [ ! -f "$file" ]; then
      files+=("$file")
    fi
  done
  if [ ${#files[@]} -gt 0 ]; then
    echo "Error: the following files do not exist:"
    for file in "${files[@]}"; do
      printf " - %s\n" "$file"
    done
    echo "This is the content of the dist directory:"
    ls -l dist/ 2>/dev/null || echo "dist/ directory does not exist"
    exit 1
  fi
}

set_files_based_on_platform() {
  case $PLATFORM in
    linux)
      FILES=("${LINUX_FILES[@]}")
      ;;
    windows)
      FILES=("${WINDOWS_FILES[@]}")
      ;;
    macos)
      FILES=("${MACOS_FILES[@]}")
      ;;
    all)
      FILES=("${ALL_FILES[@]}")
      ;;
    *)
      echo "Error: PLATFORM $PLATFORM is not supported"
      exit 1
      ;;
  esac
}

print_files() {
  echo "Files to upload:"
  for file in "${FILES[@]}"; do
    printf " - %s\n" "$file"
  done
}

publish_release() {
  local draft
  draft="$(gh release view "$GH_TAG" --json isDraft --jq .isDraft)"
  if [ "$draft" = "true" ]; then
    echo "Publishing release $GH_TAG"
    gh release edit "$GH_TAG" --draft=false
  fi
}

wait_for_public_asset() {
  if [ -z "${GITHUB_REPOSITORY:-}" ]; then
    return 0
  fi
  local asset_url="https://github.com/${GITHUB_REPOSITORY}/releases/download/${GH_TAG}/timetrack_amd64.deb"
  local attempt status
  for attempt in 1 2 3 4 5 6 7 8 9 10 11 12; do
    status="$(curl -sI -o /dev/null -w '%{http_code}' -L "$asset_url" || true)"
    if [ "$status" = "200" ]; then
      echo "Release asset is publicly available: $asset_url"
      return 0
    fi
    echo "Waiting for $asset_url (HTTP $status, attempt $attempt)"
    sleep 5
  done
  echo "Error: release asset is not publicly downloadable: $asset_url"
  exit 1
}

do_gh_release() {
  if [ "$RELEASE_ACTION" == "edit" ]; then
    if [ -z "${REPLACE:-}" ]; then
      echo "Trying to upload files to existing release $GH_TAG"
      print_files
      gh release upload --clobber "$GH_TAG" "${FILES[@]}"
    else
      echo "Overwriting existing release $GH_TAG"
      print_files
      gh release upload --clobber "$GH_TAG" "${FILES[@]}"
    fi
    publish_release
  else
    echo "Creating new release $GH_TAG"
    print_files
    gh release create --generate-notes "$GH_TAG" "${FILES[@]}"
  fi
  if [ "$PLATFORM" = "all" ]; then
    wait_for_public_asset
  fi
}

release() {
  set_release_action
  set_files_based_on_platform
  check_files_exist
  do_gh_release
}

release
