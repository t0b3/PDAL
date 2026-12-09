#!/bin/bash
#
# Build and run test/consumer against the PDAL installed into $CONDA_PREFIX
# by compile.sh, to check what a downstream project sees:
#
#   1. the exported CMake package (PDALConfig.cmake, PDALTargets.cmake)
#   2. the pkg-config file (pdal.pc)
#
set -e

BASE=`pwd`
BUILD_DIR="$BASE/test/consumer/_build"

rm -rf "$BUILD_DIR"

#
# CMake
#
cmake -G Ninja -S "$BASE/test/consumer" -B "$BUILD_DIR" \
    -DCMAKE_PREFIX_PATH="$CONDA_PREFIX"
cmake --build "$BUILD_DIR" -v

"$BUILD_DIR/consumer_target"
"$BUILD_DIR/consumer_legacy"

#
# pkg-config: compile with nothing but the flags from pdal.pc.
#
export PKG_CONFIG_PATH="$CONDA_PREFIX/lib/pkgconfig:$CONDA_PREFIX/lib64/pkgconfig:$CONDA_PREFIX/share/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"

PDAL_CFLAGS=$(pkg-config --cflags pdal)
PDAL_LIBS=$(pkg-config --libs pdal)
PDAL_LIBDIR=$(pkg-config --variable=libdir pdal)
echo "pkg-config --cflags pdal: $PDAL_CFLAGS"
echo "pkg-config --libs pdal:   $PDAL_LIBS"

#
# The include flags of pdal.pc itself must locate the PDAL headers.
# When PDAL shares its prefix with its dependencies (as in conda), a
# dependency's -I flag can point at the same include directory and hide a
# broken pdal.pc. So resolve the flags again with every required package
# replaced by an empty stub, leaving only PDAL's own flags, and look for a
# PDAL header the way the compiler would for #include <pdal/...>.
#
STUB_DIR="$BUILD_DIR/pkgconfig-stubs"
mkdir -p "$STUB_DIR"
for DEP in $( (pkg-config --print-requires pdal; pkg-config --print-requires-private pdal) | awk '{print $1}')
do
    printf 'Name: %s\nDescription: stub\nVersion: 999\n' "$DEP" > "$STUB_DIR/$DEP.pc"
done
# ALLOW_SYSTEM_CFLAGS: keep -I/usr/include if PDAL is installed to /usr.
PDAL_OWN_INCLUDES=$(PKG_CONFIG_ALLOW_SYSTEM_CFLAGS=1 \
    PKG_CONFIG_PATH="$STUB_DIR:$PKG_CONFIG_PATH" \
    pkg-config --cflags-only-I pdal)
echo "include flags from pdal.pc itself: $PDAL_OWN_INCLUDES"

FOUND=""
for FLAG in $PDAL_OWN_INCLUDES
do
    if [ -f "${FLAG#-I}/pdal/pdal_features.hpp" ]; then
        FOUND="${FLAG#-I}"
    fi
done
if [ -z "$FOUND" ]; then
    echo "ERROR: <pdal/pdal_features.hpp> is not reachable through the" \
         "include flags of pdal.pc ($PDAL_OWN_INCLUDES)" >&2
    exit 1
fi

${CXX:-c++} -std=c++17 "$BASE/test/consumer/main.cpp" \
    -o "$BUILD_DIR/consumer_pkgconfig" \
    $PDAL_CFLAGS $PDAL_LIBS -Wl,-rpath,"$PDAL_LIBDIR"

"$BUILD_DIR/consumer_pkgconfig"
