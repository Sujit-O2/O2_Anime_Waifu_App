#!/bin/bash
# Run Flutter app with clean logs
# Usage: ./run.sh [flutter run args]
# Examples:
#   ./run.sh                    # auto-detect device
#   ./run.sh -d V2253           # specific device
#   ./run.sh --release          # release mode

NOISE_PATTERN='I/gralloc4|D/BLASTBufferQueue|D/ViewRootImpl|V/ImeFocusController|D/WM-|E/FlutterGeolocator'

flutter run "$@" 2>&1 | grep -vE "$NOISE_PATTERN"
