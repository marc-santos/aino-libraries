#!/bin/zsh
# Shared configuration for the native dependency builds.
# Sourced by the other scripts; not meant to be run directly.

set -euo pipefail

VENDOR_DIR="${0:A:h:h}"
# FFmpeg's configure can't handle spaces in paths (the project lives in
# "Untitled Project"), so all build paths go through a space-free symlink.
# Each checkout (a git worktree has its own .build) gets its own symlink, named
# by a hash of its path, so two checkouts never re-point each other's.
REAL_BUILD_ROOT="$VENDOR_DIR/.build"
BUILD_ROOT="${TMPDIR:-/tmp}/aino-vendor-build-$(print -rn -- "$REAL_BUILD_ROOT" | shasum | cut -c1-8)"
mkdir -p "$REAL_BUILD_ROOT"
[[ "$(readlink "$BUILD_ROOT" 2>/dev/null)" == "$REAL_BUILD_ROOT" ]] || ln -sfn "$REAL_BUILD_ROOT" "$BUILD_ROOT"
SRC_DIR="$BUILD_ROOT/src"          # downloaded third-party sources (untrusted)
WORK_DIR="$BUILD_ROOT/work"        # per-platform build trees
PREFIX_ROOT="$BUILD_ROOT/prefix"   # per-platform install prefixes
VENV_DIR="$BUILD_ROOT/venv"        # meson, ninja, pkgconf, cmake
OUTPUT_DIR="$VENDOR_DIR/Frameworks"

MIN_IOS="17.0"
MIN_TVOS="17.0"
JOBS="$(sysctl -n hw.ncpu)"

# Pinned upstream versions. Publish these exact sources alongside each app
# release to meet the LGPL's source-distribution requirement.
typeset -A VERSIONS=(
    dav1d       1.5.5
    ffmpeg      n8.1.3
    fribidi     v1.0.18
    freetype    VER-2-14-3
    harfbuzz    15.1.0
    libass      0.17.5
    libplacebo  v7.387.0
    mpv         v0.42.0
    libsmb2     v6.0.0
    libnfs      libnfs-8.0.1
    libssh2     libssh2-1.11.1
    mbedtls     v3.6.8
)
typeset -A REPOS=(
    dav1d       https://code.videolan.org/videolan/dav1d.git
    ffmpeg      https://github.com/FFmpeg/FFmpeg.git
    fribidi     https://github.com/fribidi/fribidi.git
    freetype    https://github.com/freetype/freetype.git
    harfbuzz    https://github.com/harfbuzz/harfbuzz.git
    libass      https://github.com/libass/libass.git
    libplacebo  https://code.videolan.org/videolan/libplacebo.git
    mpv         https://github.com/mpv-player/mpv.git
    libsmb2     https://github.com/sahlberg/libsmb2.git
    libnfs      https://github.com/sahlberg/libnfs.git
    libssh2     https://github.com/libssh2/libssh2.git
    mbedtls     https://github.com/Mbed-TLS/mbedtls.git
)

# Platforms we build: name -> "sdk clang-target"
PLATFORMS=(iphoneos iphonesimulator appletvos appletvsimulator)
typeset -A TARGETS=(
    iphoneos         arm64-apple-ios$MIN_IOS
    iphonesimulator  arm64-apple-ios$MIN_IOS-simulator
    appletvos        arm64-apple-tvos$MIN_TVOS
    appletvsimulator arm64-apple-tvos$MIN_TVOS-simulator
)

TOOLS_BIN="$BUILD_ROOT/bin"          # pkg-config shim pointing at the real pkgconf binary
export PATH="$TOOLS_BIN:$VENV_DIR/bin:$PATH"

log() { print -P "%F{cyan}==>%f $*" }

sdk_path() { xcrun --sdk "$1" --show-sdk-path }

is_tvos() { [[ $1 == appletv* ]] }
is_simulator() { [[ $1 == *simulator ]] }
min_os() { if is_tvos $1; then print -r -- $MIN_TVOS; else print -r -- $MIN_IOS; fi }
# CMAKE_SYSTEM_NAME for a platform.
cmake_system() { if is_tvos $1; then print tvOS; else print iOS; fi }

# Writes a meson cross file for a platform and prints its path.
cross_file() {
    local platform=$1 target=${TARGETS[$1]} sdk=$(sdk_path $1)
    local file="$WORK_DIR/$platform/cross.ini"
    local subsystem=ios
    is_tvos $platform && subsystem=tvos
    is_simulator $platform && subsystem=$subsystem-simulator
    mkdir -p "${file:h}"
    cat > "$file" <<CROSS
[binaries]
c = ['$(xcrun --sdk $platform -f clang)']
cpp = ['$(xcrun --sdk $platform -f clang++)']
objc = ['$(xcrun --sdk $platform -f clang)']
objcpp = ['$(xcrun --sdk $platform -f clang++)']
ar = ['$(xcrun --sdk $platform -f ar)']
strip = ['$(xcrun --sdk $platform -f strip)']
pkg-config = ['$TOOLS_BIN/pkg-config']

[built-in options]
c_args = ['-target', '$target', '-isysroot', '$sdk', '-fno-common']
cpp_args = ['-target', '$target', '-isysroot', '$sdk', '-fno-common']
objc_args = ['-target', '$target', '-isysroot', '$sdk', '-fno-common']
objcpp_args = ['-target', '$target', '-isysroot', '$sdk', '-fno-common']
c_link_args = ['-target', '$target', '-isysroot', '$sdk']
cpp_link_args = ['-target', '$target', '-isysroot', '$sdk']
objc_link_args = ['-target', '$target', '-isysroot', '$sdk']
objcpp_link_args = ['-target', '$target', '-isysroot', '$sdk']

[properties]
pkg_config_libdir = ['$PREFIX_ROOT/$platform/lib/pkgconfig']

[host_machine]
system = 'darwin'
subsystem = '$subsystem'
kernel = 'xnu'
cpu_family = 'aarch64'
cpu = 'arm64'
endian = 'little'
CROSS
    print -r -- "$file"
}

# Applies Aino's patches in scripts/patches/<name>/ (in name order) to a fetched source. A clone
# (fetch-sources.sh; builds happen in WORK_DIR) goes back to its pinned tag first, so a patch
# removed or changed since the last build never stays in it, and rebuilding is safe. A source
# unpacked from a published tarball has no clone to go back to: there a patch already applied is
# skipped, and one that fits neither way stops the build (unpack the tarball again). git looks no
# higher than the source for a repository: inside another one (Aino's own checkout) `git apply`
# would take the patch's files to be outside it and skip them without a word.
apply_patches() {
    local name=$1 src="$SRC_DIR/$1" patch is_clone=false
    local -x GIT_CEILING_DIRECTORIES="${SRC_DIR:A}"
    [[ -e "$src/.git" ]] && is_clone=true
    if $is_clone; then
        git -C "$src" checkout --quiet -- .
        git -C "$src" clean -fdq
    fi
    for patch in "$VENDOR_DIR/scripts/patches/$name"/*.patch(N); do
        if ! $is_clone && git -C "$src" apply --reverse --check "$patch" 2>/dev/null; then
            continue
        fi
        log "patch: $name ${patch:t}"
        git -C "$src" apply "$patch"
    done
}

# Common meson setup for a static, release build into the platform prefix.
meson_build() {
    local name=$1 platform=$2; shift 2
    local build="$WORK_DIR/$platform/$name"
    local prefix="$PREFIX_ROOT/$platform"
    log "meson: $name ($platform)"
    rm -rf "$build"
    PKG_CONFIG_LIBDIR="$prefix/lib/pkgconfig" meson setup "$build" "$SRC_DIR/$name" \
        --cross-file "$(cross_file $platform)" \
        --prefix "$prefix" --libdir lib \
        --buildtype release -Ddefault_library=static -Db_ndebug=true \
        "$@"
    meson compile -C "$build" -j "$JOBS"
    meson install -C "$build" --quiet
}

# Wraps a dylib + headers into an iOS or tvOS framework bundle.
#   make_framework <Name> <platform> <dylib> <modulemap-umbrella-header> <headers...>
make_framework() {
    local name=$1 platform=$2 dylib=$3 umbrella=$4; shift 4
    local fw="$WORK_DIR/$platform/frameworks/$name.framework"
    local supported
    case $platform in
        iphoneos)         supported=iPhoneOS ;;
        iphonesimulator)  supported=iPhoneSimulator ;;
        appletvos)        supported=AppleTVOS ;;
        appletvsimulator) supported=AppleTVSimulator ;;
    esac
    rm -rf "$fw"; mkdir -p "$fw/Headers" "$fw/Modules"
    cp "$dylib" "$fw/$name"
    cp "$@" "$fw/Headers/"
    cp "$umbrella" "$fw/Headers/"
    cat > "$fw/Modules/module.modulemap" <<MAP
framework module $name {
    umbrella header "${umbrella:t}"
    export *
    module * { export * }
}
MAP
    cat > "$fw/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleDevelopmentRegion</key><string>en</string>
    <key>CFBundleExecutable</key><string>$name</string>
    <key>CFBundleIdentifier</key><string>com.JoyfulDowntime.Aino.$name</string>
    <key>CFBundleInfoDictionaryVersion</key><string>6.0</string>
    <key>CFBundleName</key><string>$name</string>
    <key>CFBundlePackageType</key><string>FMWK</string>
    <key>CFBundleShortVersionString</key><string>1.0</string>
    <key>CFBundleVersion</key><string>1</string>
    <key>CFBundleSupportedPlatforms</key><array><string>$supported</string></array>
    <key>MinimumOSVersion</key><string>$(min_os $platform)</string>
</dict>
</plist>
PLIST
    # Apple's privacy manifest, for a library that calls a required-reason API (check-frameworks.sh
    # checks each manifest names every category its binary imports). Libmpv: stat/fstat/lstat on the
    # files it plays (C617.1 in Aino's container, 3B52.1 picked in Files), mach_absolute_time for its
    # clock (35F9.1), and fstatfs, which mpv uses to tell a network file system (no exact reason;
    # E174.1 is the closest). Libmbedtls: stat in its certificate-folder loader (C617.1; Aino doesn't
    # call it). Libsmb2, Libnfs and Libssh2 call none, so they have no manifest.
    local manifest="$VENDOR_DIR/scripts/privacy/$name.xcprivacy"
    [[ -f "$manifest" ]] && cp "$manifest" "$fw/PrivacyInfo.xcprivacy"
    print -r -- "$fw"
}

# Combines the per-platform frameworks into Frameworks/<Name>.xcframework, once
# every platform has one (from this run or an earlier one), so one platform can
# be rebuilt without rebuilding the rest.
make_xcframework() {
    local name=$1 args=() fw
    for platform in $PLATFORMS; do
        fw="$WORK_DIR/$platform/frameworks/$name.framework"
        if [[ ! -d "$fw" ]]; then
            log "Not creating $name.xcframework yet: no $platform build"
            return 0
        fi
        args+=(-framework "$fw")
    done
    mkdir -p "$OUTPUT_DIR"
    rm -rf "$OUTPUT_DIR/$name.xcframework"
    xcodebuild -create-xcframework "${args[@]}" -output "$OUTPUT_DIR/$name.xcframework" >/dev/null
    log "Created $OUTPUT_DIR/$name.xcframework"
}
