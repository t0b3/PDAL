#!/bin/bash
#
# Build and run test/consumer against the PDAL installed into $CONDA_PREFIX
# by compile.sh, to check the exported CMake package (PDALConfig.cmake,
# PDALTargets.cmake) from a downstream project's point of view.
#
set -e

BASE=`pwd`
BUILD_DIR="$BASE/test/consumer/_build"

rm -rf "$BUILD_DIR"
cmake -G Ninja -S "$BASE/test/consumer" -B "$BUILD_DIR" \
    -DCMAKE_PREFIX_PATH="$CONDA_PREFIX"
cmake --build "$BUILD_DIR" -v

"$BUILD_DIR/consumer_target"
"$BUILD_DIR/consumer_legacy"
