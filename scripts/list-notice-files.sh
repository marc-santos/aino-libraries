#!/bin/zsh
# Lists the FFmpeg files compiled for iOS that carry a license notice of their own
# (BSD, MIT, ISC, zlib-style, public domain), plus the headers those files include.
# Feed the list to extract_notices.py to rebuild Aino/Licenses/Notices-FFmpeg.txt:
#   zsh Vendor/scripts/list-notice-files.sh > /tmp/files.txt
#   (cd Vendor/.build/src/ffmpeg && python3 -I ../../../scripts/extract_notices.py "" $(cat /tmp/files.txt))
# Then put the header back on top (see the current file) and check the diff.
source "${0:A:h}/env.sh"
setopt null_glob
local pattern='Permission is hereby granted|Redistribution and use in source|Permission to use, copy, modify|in the public domain|placed in the public domain|Apache License'
local work="$WORK_DIR/iphoneos/ffmpeg" src="$SRC_DIR/ffmpeg"
cd "$src"
local -a sources=()
for object in ${(f)"$(cd "$work" && find . -name '*.o' | sed 's|^\./||; s|\.o$||')"}; do
    for ext in c S m; do [[ -f "$object.$ext" ]] && sources+=("$object.$ext"); done
done
grep -l -E "$pattern" $sources
# Headers with their own notice that a compiled file includes (not MIPS or CUDA ones).
for header in $(grep -l -E "$pattern" $(find libav* libsw* -name '*.h') | grep -v -E '/mips/|cuda'); do
    grep -l -F "${header:t}\"" ${sources:#*.S} >/dev/null 2>&1 && echo "$header"
done
