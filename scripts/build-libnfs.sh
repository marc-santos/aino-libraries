#!/bin/zsh
# Builds Frameworks/Libnfs.xcframework: libnfs (LGPL-2.1+) as a dynamic
# framework exporting only the nfs_*, nfs4_* and mount_* API.
#
# libnfs's utilities and examples are GPL; they are never built here (only the
# library in lib/ and include/, which is LGPL). Multithreading stays off: the
# app serializes every call on a connection behind a lock, as it does for SMB.
#
# Usage: build-libnfs.sh [platform ...]   (default: all platforms)
source "${0:A:h}/env.sh"

build_libnfs() {
    local platform=$1 build="$WORK_DIR/$platform/libnfs" prefix="$PREFIX_ROOT/$platform"
    log "cmake: libnfs ($platform)"
    rm -rf "$build"; mkdir -p "${build:h}"
    cmake -S "$SRC_DIR/libnfs" -B "$build" -G Ninja \
        -DCMAKE_SYSTEM_NAME=$(cmake_system $platform) \
        -DCMAKE_OSX_SYSROOT=$platform \
        -DCMAKE_OSX_ARCHITECTURES=arm64 \
        -DCMAKE_OSX_DEPLOYMENT_TARGET=$(min_os $platform) \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX="$prefix" \
        -DCMAKE_POLICY_VERSION_MINIMUM=3.5 \
        -DBUILD_SHARED_LIBS=OFF \
        -DENABLE_TESTS=OFF \
        -DENABLE_UTILS=OFF \
        -DENABLE_EXAMPLES=OFF \
        -DENABLE_DOCUMENTATION=OFF \
        -DENABLE_MULTITHREADING=OFF \
        -DCMAKE_DISABLE_FIND_PACKAGE_GSSAPI=TRUE \
        > "$build.configure.log"
    cmake --build "$build" -j "$JOBS" > /dev/null
    cmake --install "$build" > /dev/null
}

link_libnfs() {
    local platform=$1 sdk=$(sdk_path $1) target=${TARGETS[$1]} prefix="$PREFIX_ROOT/$platform"
    local out="$WORK_DIR/$platform/link-nfs"
    mkdir -p "$out"
    print '_nfs_*\n_nfs4_*\n_mount_*\n_free_nfs_srvr_list' > "$out/exports.txt"

    log "link: Libnfs ($platform)"
    xcrun --sdk $platform clang -target $target -isysroot "$sdk" \
        -dynamiclib -o "$out/Libnfs" \
        -install_name @rpath/Libnfs.framework/Libnfs \
        -compatibility_version 1 -current_version 1 \
        -Wl,-force_load,"$prefix/lib/libnfs.a" \
        -Wl,-exported_symbols_list,"$out/exports.txt" \
        -Wl,-dead_strip -Wl,-x

    # libnfs's headers include each other as <nfsc/...>; rewrite to quoted
    # includes so they work inside a flat framework Headers directory.
    local headers="$out/headers"
    rm -rf "$headers"; mkdir -p "$headers"
    for header in "$prefix/include/nfsc/"*.h; do
        sed -E 's|#include <nfsc/([^>]+)>|#include "\1"|' "$header" > "$headers/${header:t}"
    done

    # Not named Libnfs.h: on a case-insensitive file system that would
    # collide with libnfs's own libnfs.h.
    cat > "$out/LibnfsUmbrella.h" <<'H'
// Umbrella header for libnfs.
#include <stdint.h>
#include <stddef.h>
#include <time.h>
#include <sys/time.h>
#include <sys/types.h>
#include "libnfs.h"
#include "libnfs-zdr.h"
#include "libnfs-raw.h"
#include "libnfs-raw-mount.h"
H
    # libnfs.h is the API. The mount header is public too: the list of a server's
    # exports (mount_getexports) is made of its `exportnode` structs.
    make_framework Libnfs $platform "$out/Libnfs" "$out/LibnfsUmbrella.h" \
        "$headers/libnfs.h" "$headers/libnfs-zdr.h" "$headers/libnfs-raw.h" "$headers/libnfs-raw-mount.h" > /dev/null
}

platforms=(${@:-$PLATFORMS})
for platform in $platforms; do
    build_libnfs $platform
    link_libnfs $platform
done
make_xcframework Libnfs
