#!/bin/zsh
# Checks every slice of the built xcframeworks: the platform and minimum OS the
# binary was built for, that it matches its Info.plist, and that it exports only
# the library's own API (anything else would leak a bundled library's symbols).
# It also checks that a slice importing a required-reason API has a privacy manifest naming it.
#
# Usage: check-frameworks.sh [Name ...]   (default: Libmpv Libsmb2 Libnfs Libssh2 Libmbedtls)
source "${0:A:h}/env.sh"

# The exported symbols each framework may have (zsh patterns).
typeset -A ALLOWED=(
    # mpv's API and FFmpeg's public one (FFMPEG_EXPORTS in build-libmpv.sh).
    Libmpv  '(_mpv_*|_av_*|_avformat_*|_avio_*|_avcodec_*|_avutil_*)'
    Libsmb2 '(_smb2_*|_nterror_to_str|_nterror_to_errno)'
    Libnfs  '(_nfs_*|_nfs4_*|_mount_*|_free_nfs_srvr_list)'
    Libssh2 '(_libssh2_*)'
    # Mbed TLS's API (libssh2 and the FTPS client use it), with its PSA crypto functions.
    Libmbedtls '(_mbedtls_*|_psa_*)'
)
# Apple's required-reason C APIs and their manifest category (developer.apple.com, "Describing use of
# required reason API"); a framework importing one needs a PrivacyInfo.xcprivacy that names it.
typeset -A REASON_APIS=(
    _stat NSPrivacyAccessedAPICategoryFileTimestamp   _fstat NSPrivacyAccessedAPICategoryFileTimestamp
    _lstat NSPrivacyAccessedAPICategoryFileTimestamp  _fstatat NSPrivacyAccessedAPICategoryFileTimestamp
    _getattrlist NSPrivacyAccessedAPICategoryFileTimestamp  _fgetattrlist NSPrivacyAccessedAPICategoryFileTimestamp
    _getattrlistat NSPrivacyAccessedAPICategoryFileTimestamp  _getattrlistbulk NSPrivacyAccessedAPICategoryFileTimestamp
    _statfs NSPrivacyAccessedAPICategoryDiskSpace     _fstatfs NSPrivacyAccessedAPICategoryDiskSpace
    _statvfs NSPrivacyAccessedAPICategoryDiskSpace    _fstatvfs NSPrivacyAccessedAPICategoryDiskSpace
    _mach_absolute_time NSPrivacyAccessedAPICategorySystemBootTime
)
# Slice folder -> "platform name in the binary" and the minimum OS expected.
typeset -A SLICE_PLATFORM=(
    ios-arm64            IOS
    ios-arm64-simulator  IOSSIMULATOR
    tvos-arm64           TVOS
    tvos-arm64-simulator TVOSSIMULATOR
)
typeset -A SLICE_MIN=(
    ios-arm64            $MIN_IOS
    ios-arm64-simulator  $MIN_IOS
    tvos-arm64           $MIN_TVOS
    tvos-arm64-simulator $MIN_TVOS
)

failures=0
fail() { print -P "%F{red}FAIL%f $*"; (( failures += 1 )) }

names=(Libmpv Libsmb2 Libnfs Libssh2 Libmbedtls); (( $# )) && names=($@)
for name in $names; do
    xcf="$OUTPUT_DIR/$name.xcframework"
    [[ -d "$xcf" ]] || { fail "$name: no $xcf"; continue }
    for slice in ${(k)SLICE_PLATFORM}; do
        fw="$xcf/$slice/$name.framework"
        [[ -d "$fw" ]] || { fail "$name $slice: missing"; continue }
        binary="$fw/$name"

        archs=$(lipo -archs "$binary")
        [[ $archs == arm64 ]] || fail "$name $slice: architectures '$archs', expected arm64"

        build=$(vtool -show-build "$binary")
        platform=$(print -r -- "$build" | awk '/platform/ { print $2; exit }')
        minos=$(print -r -- "$build" | awk '/minos/ { print $2; exit }')
        [[ $platform == ${SLICE_PLATFORM[$slice]} ]] || fail "$name $slice: built for $platform"
        [[ $minos == ${SLICE_MIN[$slice]} ]] || fail "$name $slice: minimum OS $minos, expected ${SLICE_MIN[$slice]}"

        plist_min=$(/usr/libexec/PlistBuddy -c 'Print :MinimumOSVersion' "$fw/Info.plist")
        [[ $plist_min == $minos ]] || fail "$name $slice: Info.plist says $plist_min, binary $minos"

        pattern=${ALLOWED[$name]}
        extra=(${(f)"$(nm -gU "$binary" | awk '{ print $3 }' | while read -r sym; do
            [[ $sym == ${~pattern} ]] || print -r -- $sym
        done)"})
        (( ${#extra} == 0 )) || fail "$name $slice: exports ${#extra} other symbols, e.g. ${extra[1]}"

        # Every required-reason category the binary imports is named in its privacy manifest.
        manifest="$fw/PrivacyInfo.xcprivacy"
        imported=(${(f)"$(nm -u "$binary" | sed -E 's/\$INODE64$//')"})
        for symbol category in ${(kv)REASON_APIS}; do
            (( ${imported[(Ie)$symbol]} )) || continue
            if [[ ! -f "$manifest" ]]; then
                fail "$name $slice: imports $symbol but has no PrivacyInfo.xcprivacy"
            elif ! plutil -extract NSPrivacyAccessedAPITypes xml1 -o - "$manifest" | grep -q "<string>$category</string>"; then
                fail "$name $slice: imports $symbol but its manifest doesn't name $category"
            fi
        done
        [[ ! -f "$manifest" ]] || plutil -lint -s "$manifest" || fail "$name $slice: PrivacyInfo.xcprivacy doesn't parse"

        print "ok   $name $slice ($platform $minos)"
    done
done

(( failures == 0 )) || { print -P "%F{red}$failures problem(s)%f"; exit 1 }
print "All slices check out."
