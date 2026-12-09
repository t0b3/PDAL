#!/bin/bash
#
# Build the examples against the PDAL installed into $CONDA_PREFIX.
#
# "writing" links the imported target PDAL::PDAL; the plugin examples
# use the PDAL_LIBRARIES / PDAL_INCLUDE_DIRS variables. Together they
# cover both ways downstream projects consume PDAL's CMake package.
# Finally, "writing" is built once more with nothing but the flags from
# pdal.pc, to check the pkg-config file.
#
# This script is sourced by a step that does not run with "bash -e", so
# a failing example must stop the script explicitly; otherwise only the
# result of the last example would decide the step.

export BASE=`pwd`
for EXAMPLE in writing writing-filter writing-kernel \
    writing-reader writing-writer
do
    cd $BASE/examples/$EXAMPLE
    rm -rf _build
    rm -rf build
    mkdir -p _build || exit 1
    cd _build || exit 1
    cmake -G "Ninja" .. -DPDAL_DIR=$CONDA_PREFIX/lib/cmake/PDAL || exit 1
    cmake --build . -v || exit 1
done
cd $BASE

#
# pkg-config
#
export PKG_CONFIG_PATH="$CONDA_PREFIX/lib/pkgconfig:$CONDA_PREFIX/lib64/pkgconfig:$CONDA_PREFIX/share/pkgconfig${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
PKGCONFIG_BUILD="$BASE/examples/writing/_build_pkgconfig"
rm -rf "$PKGCONFIG_BUILD"
mkdir -p "$PKGCONFIG_BUILD" || exit 1

PDAL_CFLAGS=$(pkg-config --cflags pdal) || exit 1
PDAL_LIBS=$(pkg-config --libs pdal) || exit 1
echo "pkg-config --cflags pdal: $PDAL_CFLAGS"
echo "pkg-config --libs pdal:   $PDAL_LIBS"

# The include flags of pdal.pc itself must locate the PDAL headers.
# PDAL shares $CONDA_PREFIX with its dependencies, so gdal.pc adds
# -I$CONDA_PREFIX/include and would hide a broken pdal.pc in the build
# below. Resolve the flags again with every required package replaced by
# an empty stub, leaving only PDAL's own flags, and look for a PDAL
# header the way the compiler resolves #include <pdal/...>.
STUB_DIR="$PKGCONFIG_BUILD/stubs"
mkdir -p "$STUB_DIR" || exit 1
for DEP in $( (pkg-config --print-requires pdal; pkg-config --print-requires-private pdal) | awk '{print $1}')
do
    printf 'Name: %s\nDescription: stub\nVersion: 999\n' "$DEP" > "$STUB_DIR/$DEP.pc"
done
# ALLOW_SYSTEM_CFLAGS: keep -I/usr/include if PDAL is installed to /usr.
PDAL_OWN_INCLUDES=$(PKG_CONFIG_ALLOW_SYSTEM_CFLAGS=1 \
    PKG_CONFIG_PATH="$STUB_DIR:$PKG_CONFIG_PATH" \
    pkg-config --cflags-only-I pdal) || exit 1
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

# Build the "writing" example with only the pkg-config flags.
${CXX:-c++} -std=c++17 "$BASE/examples/writing/tutorial.cpp" \
    -o "$PKGCONFIG_BUILD/tutorial" $PDAL_CFLAGS $PDAL_LIBS || exit 1
echo "Built examples/writing with pkg-config"
