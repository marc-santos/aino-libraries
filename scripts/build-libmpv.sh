#!/bin/zsh
# Builds Frameworks/Libmpv.xcframework: mpv + FFmpeg + libplacebo + libass
# (+ freetype, harfbuzz, fribidi, dav1d) linked into ONE dynamic library.
#
# Licensing: everything is built in LGPL / permissive mode. mpv uses
# -Dgpl=false and FFmpeg is configured without --enable-gpl/--enable-nonfree.
# dav1d is BSD-2-Clause. Shipping it as a dynamic framework keeps the LGPL parts
# replaceable.
#
# Usage: build-libmpv.sh [platform ...]   (default: all platforms)
source "${0:A:h}/env.sh"

build_fribidi() {
    meson_build fribidi $1 -Ddocs=false -Dbin=false -Dtests=false
}

build_freetype() {
    meson_build freetype $1 -Dharfbuzz=disabled -Dpng=disabled -Dbzip2=disabled \
        -Dbrotli=disabled -Dzlib=disabled -Dtests=disabled
}

build_harfbuzz() {
    meson_build harfbuzz $1 -Dfreetype=enabled -Dglib=disabled -Dgobject=disabled \
        -Dcairo=disabled -Dicu=disabled -Dchafa=disabled -Dcoretext=enabled \
        -Dtests=disabled -Ddocs=disabled -Dutilities=disabled -Dintrospection=disabled \
        -Dcpp_std=c++17
}

build_libass() {
    meson_build libass $1 -Dfontconfig=disabled -Ddirectwrite=disabled -Dcoretext=enabled \
        -Dasm=disabled -Dlibunibreak=disabled -Drequire-system-font-provider=true
}

build_libplacebo() {
    meson_build libplacebo $1 -Dvulkan=disabled -Dopengl=enabled -Dgl-proc-addr=disabled \
        -Dd3d11=disabled -Dglslang=disabled -Dshaderc=disabled -Dlcms=disabled \
        -Ddovi=enabled -Dlibdovi=disabled -Ddemos=false -Dtests=false -Dbench=false \
        -Dfuzz=false -Dunwind=disabled -Dxxhash=disabled
}

# AV1 in software: FFmpeg's own AV1 decoder only drives hardware (VideoToolbox, on chips
# that have an AV1 decoder), so without dav1d AV1 doesn't play on older iPhones or the
# Apple TV. FFmpeg lists libdav1d ahead of its own decoder, and mpv still picks the native
# one when VideoToolbox can decode the video.
build_dav1d() {
    meson_build dav1d $1 -Denable_tools=false -Denable_examples=false -Denable_tests=false \
        -Denable_docs=false -Dlogging=false
}

build_ffmpeg() {
    local platform=$1 sdk=$(sdk_path $1) target=${TARGETS[$1]}
    local build="$WORK_DIR/$platform/ffmpeg" prefix="$PREFIX_ROOT/$platform"
    log "configure: ffmpeg ($platform)"
    rm -rf "$build"; mkdir -p "$build"
    (
        cd "$build"
        # No --enable-gpl / --enable-nonfree: keeps FFmpeg LGPL-2.1+. pkg-config looks
        # only in the platform prefix (for dav1d), never at the Mac's own libraries.
        PKG_CONFIG_LIBDIR="$prefix/lib/pkgconfig" "$SRC_DIR/ffmpeg/configure" \
            --prefix="$prefix" \
            --enable-cross-compile --target-os=darwin --arch=aarch64 \
            --cc="$(xcrun --sdk $platform -f clang)" \
            --cxx="$(xcrun --sdk $platform -f clang++)" \
            --ar="$(xcrun --sdk $platform -f ar)" \
            --ranlib="$(xcrun --sdk $platform -f ranlib)" \
            --strip="$(xcrun --sdk $platform -f strip)" \
            --sysroot="$sdk" \
            --extra-cflags="-target $target" \
            --extra-ldflags="-target $target" \
            --pkg-config="$TOOLS_BIN/pkg-config" --pkg-config-flags=--static \
            --enable-static --disable-shared --enable-pic \
            --disable-programs --disable-doc --disable-debug \
            --disable-avdevice --disable-indevs --disable-outdevs \
            --disable-xlib --disable-libxcb --disable-sdl2 \
            --enable-videotoolbox --enable-audiotoolbox \
            --enable-libdav1d \
            > configure.log
        make -j "$JOBS" > make.log
        make install > /dev/null
    )
}

build_mpv() {
    # auto_features=disabled turns off every optional feature; we then opt in
    # to only what iOS playback needs. Aino's patches (scripts/patches/mpv) go on first.
    apply_patches mpv
    meson_build mpv $1 -Dauto_features=disabled \
        -Dlibmpv=true -Dcplayer=false -Dgpl=false -Dtests=false -Dfuzzers=false \
        -Dbuild-date=false -Diconv=enabled -Dzlib=enabled \
        -Dgl=enabled -Dplain-gl=enabled -Dios-gl=enabled \
        -Daudiounit=enabled
}

# FFmpeg's public API the app calls itself (remuxing MKV for AVPlayer; NOTES.md). Only these
# prefixes are exported: FFmpeg's internal `avpriv_`/`ff_` symbols and the other bundled
# libraries stay hidden.
FFMPEG_EXPORTS=('_av_*' '_avformat_*' '_avio_*' '_avcodec_*' '_avutil_*')
# The headers Swift imports; everything they include comes along (`copy_ffmpeg_headers`).
FFMPEG_HEADERS=(libavformat/avformat.h libavformat/avio.h libavcodec/avcodec.h)

# Copies FFmpeg's headers into the framework: the ones in FFMPEG_HEADERS and every FFmpeg header
# they include (from clang's dependency list, so headers for Vulkan, CUDA and the like stay out),
# in their library folders, with `"libavutil/…"` includes rewritten to `<Libmpv/libavutil/…>`.
copy_ffmpeg_headers() {
    local platform=$1 sdk=$(sdk_path $1) target=${TARGETS[$1]} prefix="$PREFIX_ROOT/$platform" headers=$2
    local include="$prefix/include" header
    local deps=(${(f)"$(for header in $FFMPEG_HEADERS; do print -r -- "#include <$header>"; done |
        xcrun --sdk $platform clang -target $target -isysroot "$sdk" -I"$include" -x c -M - |
        tr ' \\' '\n\n' | grep -F "$include/")"})
    (( ${#deps} )) || { print -u2 "copy_ffmpeg_headers: no headers found for $platform"; return 1 }
    for header in ${(u)deps}; do
        header=${header#$include/}
        mkdir -p "$headers/${header:h}"
        sed -E 's#^([[:space:]]*\#[[:space:]]*include[[:space:]]*)"(libav(util|codec|format)/[^"]+)"#\1<Libmpv/\2>#' \
            "$include/$header" > "$headers/$header"
    done
}

# Links all static archives into a single dylib exporting the mpv API and FFmpeg's (above).
link_libmpv() {
    local platform=$1 sdk=$(sdk_path $1) target=${TARGETS[$1]} prefix="$PREFIX_ROOT/$platform"
    local out="$WORK_DIR/$platform/link"
    mkdir -p "$out"
    print -l '_mpv_*' $FFMPEG_EXPORTS > "$out/exports.txt"

    log "link: Libmpv ($platform)"
    local libs=(${(z)"$(PKG_CONFIG_LIBDIR="$prefix/lib/pkgconfig" pkg-config --static --libs-only-l --libs-only-other mpv)"})
    # libmpv itself is force-loaded; drop it from the generic list.
    libs=(${libs:#-lmpv})
    xcrun --sdk $platform clang -target $target -isysroot "$sdk" \
        -dynamiclib -o "$out/Libmpv" \
        -install_name @rpath/Libmpv.framework/Libmpv \
        -compatibility_version 1 -current_version 1 \
        -Wl,-force_load,"$prefix/lib/libmpv.a" \
        -Wl,-force_load,"$prefix/lib/libavformat.a" \
        -L"$prefix/lib" $libs -lc++ \
        -framework AVFoundation -framework OpenGLES -framework UIKit \
        -Wl,-exported_symbols_list,"$out/exports.txt" \
        -Wl,-dead_strip -Wl,-x

    cat > "$out/Libmpv.h" <<'H'
// Umbrella header for the libmpv client, render and stream APIs, and FFmpeg's demuxing and
// muxing API (same library).
#include "client.h"
#include "render.h"
#include "render_gl.h"
#include "stream_cb.h"
#include <Libmpv/libavformat/avformat.h>
#include <Libmpv/libavformat/avio.h>
#include <Libmpv/libavcodec/avcodec.h>
H
    make_framework Libmpv $platform "$out/Libmpv" "$out/Libmpv.h" "$prefix/include/mpv/"{client,render,render_gl,stream_cb}.h > /dev/null
    copy_ffmpeg_headers $platform "$WORK_DIR/$platform/frameworks/Libmpv.framework/Headers"
}

# STEPS can limit the work, e.g. STEPS="mpv link" to rebuild only mpv.
steps=(${(z)${STEPS:-fribidi freetype harfbuzz libass dav1d ffmpeg libplacebo mpv link}})
platforms=(${@:-$PLATFORMS})
for platform in $platforms; do
    for step in $steps; do
        case $step in
            link) link_libmpv $platform ;;
            *)    build_$step $platform ;;
        esac
    done
done
make_xcframework Libmpv
