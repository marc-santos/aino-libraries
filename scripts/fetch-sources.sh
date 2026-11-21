#!/bin/zsh
# Shallow-clones each pinned dependency (plus submodules) into .build/src.
source "${0:A:h}/env.sh"
mkdir -p "$SRC_DIR"

for name in ${(k)VERSIONS}; do
    local dest="$SRC_DIR/$name" tag=${VERSIONS[$name]}
    if [[ -d "$dest/.git" ]] && [[ "$(git -C "$dest" describe --tags --exact-match 2>/dev/null)" == "$tag" ]]; then
        continue
    fi
    log "Fetching $name $tag"
    rm -rf "$dest"
    git -c advice.detachedHead=false clone --quiet --depth 1 --branch "$tag" \
        --recurse-submodules --shallow-submodules "${REPOS[$name]}" "$dest"
done
