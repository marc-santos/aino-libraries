#!/bin/zsh
# Checks every slice of the built xcframeworks: the platform and minimum OS the
# binary was built for, that it matches its Info.plist, and that it exports only
# the library's own API (anything else would leak a bundled library's symbols).
#
# Usage: check-frameworks.sh [Name ...]   (default: Libmpv Libsmb2 Libnfs)
source "${0:A:h}/env.sh"

# The exported symbols each framework may have (zsh patterns).
typeset -A ALLOWED=(
    # mpv's API and FFmpeg's public one (FFMPEG_EXPORTS in build-libmpv.sh).
    Libmpv  '(_mpv_*|_av_*|_avformat_*|_avio_*|_avcodec_*|_avutil_*)'
    Libsmb2 '(_smb2_*|_nterror_to_str|_nterror_to_errno)'
    Libnfs  '(_nfs_*|_nfs4_*|_mount_*|_free_nfs_srvr_list)'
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

names=(Libmpv Libsmb2 Libnfs); (( $# )) && names=($@)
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

        print "ok   $name $slice ($platform $minos)"
    done
done

(( failures == 0 )) || { print -P "%F{red}$failures problem(s)%f"; exit 1 }
print "All slices check out."
