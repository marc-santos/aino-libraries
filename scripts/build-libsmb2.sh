#!/bin/zsh
# Builds Frameworks/Libsmb2.xcframework: libsmb2 (LGPL-2.1+) as a dynamic
# framework exporting only the smb2_* API.
#
# Usage: build-libsmb2.sh [platform ...]   (default: all platforms)
source "${0:A:h}/env.sh"

build_libsmb2() {
    local platform=$1 build="$WORK_DIR/$platform/libsmb2" prefix="$PREFIX_ROOT/$platform"
    log "cmake: libsmb2 ($platform)"
    rm -rf "$build"; mkdir -p "${build:h}"
    cmake -S "$SRC_DIR/libsmb2" -B "$build" -G Ninja \
        -DCMAKE_SYSTEM_NAME=$(cmake_system $platform) \
        -DCMAKE_OSX_SYSROOT=$platform \
        -DCMAKE_OSX_ARCHITECTURES=arm64 \
        -DCMAKE_OSX_DEPLOYMENT_TARGET=$(min_os $platform) \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX="$prefix" \
        -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
        -DBUILD_SHARED_LIBS=OFF \
        -DENABLE_EXAMPLES=OFF \
        -DCMAKE_DISABLE_FIND_PACKAGE_LibKrb5=TRUE \
        -DCMAKE_DISABLE_FIND_PACKAGE_GSSAPI=TRUE \
        > "$build.configure.log"
    cmake --build "$build" -j "$JOBS" > /dev/null
    cmake --install "$build" > /dev/null
}

link_libsmb2() {
    local platform=$1 sdk=$(sdk_path $1) target=${TARGETS[$1]} prefix="$PREFIX_ROOT/$platform"
    local out="$WORK_DIR/$platform/link-smb2"
    mkdir -p "$out"
    print '_smb2_*\n_nterror_to_str\n_nterror_to_errno' > "$out/exports.txt"

    log "link: Libsmb2 ($platform)"
    xcrun --sdk $platform clang -target $target -isysroot "$sdk" \
        -dynamiclib -o "$out/Libsmb2" \
        -install_name @rpath/Libsmb2.framework/Libsmb2 \
        -compatibility_version 1 -current_version 1 \
        -Wl,-force_load,"$prefix/lib/libsmb2.a" \
        -Wl,-exported_symbols_list,"$out/exports.txt" \
        -Wl,-dead_strip -Wl,-x

    # libsmb2's headers include each other as <smb2/...>; rewrite to quoted
    # includes so they work inside a flat framework Headers directory.
    local headers="$out/headers"
    rm -rf "$headers"; mkdir -p "$headers"
    for header in "$prefix/include/smb2/"*.h; do
        sed -E 's|#include <smb2/([^>]+)>|#include "\1"|' "$header" > "$headers/${header:t}"
    done

    # Not named Libsmb2.h: on a case-insensitive file system that would
    # overwrite libsmb2's own libsmb2.h.
    cat > "$out/Libsmb2Umbrella.h" <<'H'
// Umbrella header for libsmb2.
#include <stdint.h>
#include <stddef.h>
#include <time.h>
#include <sys/types.h>
#include "smb2.h"
#include "libsmb2.h"
#include "smb2-errors.h"
#include "libsmb2-raw.h"
#include "libsmb2-dcerpc.h"
#include "libsmb2-dcerpc-srvsvc.h"
#include "libsmb2-dcerpc-lsa.h"
H
    make_framework Libsmb2 $platform "$out/Libsmb2" "$out/Libsmb2Umbrella.h" "$headers/"*.h > /dev/null
}

platforms=(${@:-$PLATFORMS})
for platform in $platforms; do
    build_libsmb2 $platform
    link_libsmb2 $platform
done
make_xcframework Libsmb2
