#!/usr/bin/env bash
# Builds the documentation website on Vercel (wired up in ../vercel.json).
# The Vercel project's Root Directory is `documentation`, so run from there:
#
#   bash tool/vercel_build.sh install   # fetch the pinned Flutter SDK
#   bash tool/vercel_build.sh build     # build the site for the web
#
# The site lands in build/web, which Vercel serves.
set -euo pipefail

# Keep in step with the Flutter you develop on (`flutter --version`),
# or override it with a FLUTTER_VERSION environment variable in Vercel.
FLUTTER_VERSION="${FLUTTER_VERSION:-3.50.0}"
DOCS="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
FLUTTER_DIR="${FLUTTER_DIR:-$DOCS/.flutter-sdk}"
FLUTTER="$FLUTTER_DIR/bin/flutter"

install_flutter() {
  # Flutter unpacks its Dart SDK with unzip; add it if the image lacks it.
  if ! command -v unzip >/dev/null 2>&1; then
    dnf install -y unzip
  fi

  local have=""
  if [ -x "$FLUTTER" ]; then
    have="$(git -C "$FLUTTER_DIR" describe --tags --exact-match 2>/dev/null || true)"
  fi
  if [ "$have" = "$FLUTTER_VERSION" ]; then
    echo "Flutter $FLUTTER_VERSION is already installed."
  else
    rm -rf "$FLUTTER_DIR"
    git clone --depth 1 --branch "$FLUTTER_VERSION" \
      https://github.com/flutter/flutter.git "$FLUTTER_DIR"
  fi

  "$FLUTTER" config --no-analytics >/dev/null
  "$FLUTTER" --version
  "$FLUTTER" precache --web
}

build_web() {
  cd "$DOCS"
  "$FLUTTER" pub get
  # WebAssembly where the browser can run it, JavaScript everywhere else. With
  # the headers in ../vercel.json it also draws on a second thread.
  "$FLUTTER" build web --release --wasm
}

case "${1:-}" in
  install) install_flutter ;;
  build) build_web ;;
  *)
    echo "usage: $0 install|build" >&2
    exit 64
    ;;
esac
