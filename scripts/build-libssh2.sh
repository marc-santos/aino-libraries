#!/bin/zsh
# Builds Frameworks/Libmbedtls.xcframework: Mbed TLS (Apache-2.0), exporting its mbedtls_* and psa_* API (FTPS
# uses its TLS), and Frameworks/Libssh2.xcframework: libssh2 (BSD-3-Clause), exporting only libssh2_* and linked
# against Libmbedtls for its crypto (SFTP).
#
# Usage: build-libssh2.sh [platform ...]   (default: all platforms)
source "${0:A:h}/env.sh"

# Shared CMake settings for one platform's static, release build into its prefix.
cmake_cross() {
    local platform=$1 prefix="$PREFIX_ROOT/$1"
    print -r -- \
        -DCMAKE_SYSTEM_NAME=$(cmake_system $platform) \
        -DCMAKE_OSX_SYSROOT=$platform \
        -DCMAKE_OSX_ARCHITECTURES=arm64 \
        -DCMAKE_OSX_DEPLOYMENT_TARGET=$(min_os $platform) \
        -DCMAKE_BUILD_TYPE=Release \
        -DCMAKE_INSTALL_PREFIX="$prefix" \
        -DCMAKE_FIND_ROOT_PATH="$prefix" \
        -DCMAKE_PREFIX_PATH="$prefix" \
        -DBUILD_SHARED_LIBS=OFF
}

build_mbedtls() {
    local platform=$1 build="$WORK_DIR/$platform/mbedtls"
    log "cmake: mbedtls ($platform)"
    rm -rf "$build"; mkdir -p "${build:h}"
    cmake -S "$SRC_DIR/mbedtls" -B "$build" -G Ninja ${=$(cmake_cross $platform)} \
        -DENABLE_PROGRAMS=OFF \
        -DENABLE_TESTING=OFF \
        -DMBEDTLS_FATAL_WARNINGS=OFF \
        -DUSE_SHARED_MBEDTLS_LIBRARY=OFF \
        -DUSE_STATIC_MBEDTLS_LIBRARY=ON \
        > "$build.configure.log"
    cmake --build "$build" -j "$JOBS" > /dev/null
    cmake --install "$build" > /dev/null
}

build_libssh2() {
    local platform=$1 build="$WORK_DIR/$platform/libssh2" prefix="$PREFIX_ROOT/$1"
    log "cmake: libssh2 ($platform)"
    rm -rf "$build"; mkdir -p "${build:h}"
    cmake -S "$SRC_DIR/libssh2" -B "$build" -G Ninja ${=$(cmake_cross $platform)} \
        -DCRYPTO_BACKEND=mbedTLS \
        -DMBEDTLS_INCLUDE_DIR="$prefix/include" \
        -DMBEDCRYPTO_LIBRARY="$prefix/lib/libmbedcrypto.a" \
        -DMBEDTLS_LIBRARY="$prefix/lib/libmbedtls.a" \
        -DMBEDX509_LIBRARY="$prefix/lib/libmbedx509.a" \
        -DENABLE_ZLIB_COMPRESSION=OFF \
        -DBUILD_EXAMPLES=OFF \
        -DBUILD_TESTING=OFF \
        -DLIBSSH2_BUILD_DOCS=OFF \
        > "$build.configure.log"
    cmake --build "$build" -j "$JOBS" > /dev/null
    cmake --install "$build" > /dev/null
}

link_mbedtls() {
    local platform=$1 sdk=$(sdk_path $1) target=${TARGETS[$1]} prefix="$PREFIX_ROOT/$1"
    local out="$WORK_DIR/$platform/link-mbedtls"
    mkdir -p "$out"
    print '_mbedtls_*\n_psa_*' > "$out/exports.txt"

    log "link: Libmbedtls ($platform)"
    xcrun --sdk $platform clang -target $target -isysroot "$sdk" \
        -dynamiclib -o "$out/Libmbedtls" \
        -install_name @rpath/Libmbedtls.framework/Libmbedtls \
        -compatibility_version 1 -current_version 1 \
        -Wl,-force_load,"$prefix/lib/libmbedcrypto.a" \
        -Wl,-force_load,"$prefix/lib/libmbedx509.a" \
        -Wl,-force_load,"$prefix/lib/libmbedtls.a" \
        -Wl,-exported_symbols_list,"$out/exports.txt" \
        -Wl,-dead_strip -Wl,-x

    # Mbed TLS's headers include each other as "mbedtls/..." and "psa/...": flattened, with quoted includes, so
    # they work inside a framework's Headers. psa/build_info.h only includes mbedtls/build_info.h, so it's left out.
    local headers="$out/headers"
    rm -rf "$headers"; mkdir -p "$headers"
    for header in "$prefix/include/mbedtls/"*.h "$prefix/include/psa/"*.h; do
        [[ $header == */psa/build_info.h ]] && continue
        sed -E 's|#include "(mbedtls\|psa)/([^"]+)"|#include "\2"|; s|#include <(mbedtls\|psa)/([^>]+)>|#include "\2"|' "$header" > "$headers/${header:t}"
    done
    cat > "$out/LibmbedtlsUmbrella.h" <<'H'
// Umbrella header for Mbed TLS (the TLS client FTPS uses).
#include "build_info.h"
#include "ssl.h"
#include "ctr_drbg.h"
#include "entropy.h"
#include "x509_crt.h"
#include "error.h"
#include "crypto.h"
H
    # Headers the umbrella never reads (an unused cipher, the net and timing helpers, config files behind an
    # #if that's off) stay out of the framework: clang warns for each one the umbrella doesn't include.
    local used="$out/used-headers.txt"
    xcrun --sdk $platform clang -target $target -isysroot "$sdk" -fsyntax-only -H -I "$headers" -x c \
        "$out/LibmbedtlsUmbrella.h" 2>&1 | grep -E '^\.+ ' | sed -E 's/^\.+ //' | xargs -n1 basename | sort -u > "$used"
    for header in "$headers/"*.h; do
        grep -qxF "${header:t}" "$used" || rm "$header"
    done
    make_framework Libmbedtls $platform "$out/Libmbedtls" "$out/LibmbedtlsUmbrella.h" "$headers/"*.h > /dev/null
}

link_libssh2() {
    local platform=$1 sdk=$(sdk_path $1) target=${TARGETS[$1]} prefix="$PREFIX_ROOT/$1"
    local out="$WORK_DIR/$platform/link-ssh2"
    mkdir -p "$out"
    print '_libssh2_*' > "$out/exports.txt"

    log "link: Libssh2 ($platform)"
    xcrun --sdk $platform clang -target $target -isysroot "$sdk" \
        -dynamiclib -o "$out/Libssh2" \
        -install_name @rpath/Libssh2.framework/Libssh2 \
        -compatibility_version 1 -current_version 1 \
        -Wl,-force_load,"$prefix/lib/libssh2.a" \
        -F"$WORK_DIR/$platform/frameworks" -framework Libmbedtls \
        -Wl,-exported_symbols_list,"$out/exports.txt" \
        -Wl,-dead_strip -Wl,-x

    # Not named Libssh2.h: on a case-insensitive file system that would overwrite libssh2.h.
    cat > "$out/Libssh2Umbrella.h" <<'H'
// Umbrella header for libssh2 (SFTP).
#include <stdint.h>
#include <stddef.h>
#include <sys/types.h>
#include "libssh2.h"
#include "libssh2_sftp.h"
H
    make_framework Libssh2 $platform "$out/Libssh2" "$out/Libssh2Umbrella.h" \
        "$prefix/include/libssh2.h" "$prefix/include/libssh2_sftp.h" > /dev/null
}

platforms=(${@:-$PLATFORMS})
for platform in $platforms; do
    build_mbedtls $platform
    link_mbedtls $platform
    build_libssh2 $platform
    link_libssh2 $platform
done
make_xcframework Libmbedtls
make_xcframework Libssh2
