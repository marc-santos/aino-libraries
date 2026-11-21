#!/bin/zsh
# Installs the build tools into a project-local virtualenv (no system changes).
source "${0:A:h}/env.sh"

if [[ ! -x "$VENV_DIR/bin/meson" ]]; then
    log "Creating build tool virtualenv"
    python3 -m venv "$VENV_DIR"
    "$VENV_DIR/bin/python" -m pip install --quiet --upgrade pip
    "$VENV_DIR/bin/python" -m pip install --quiet meson ninja pkgconf cmake jinja2 markupsafe
fi
# The pip pkgconf wrapper prints banners; call the bundled binary directly.
mkdir -p "$TOOLS_BIN"
ln -sf "$(print -r -- "$VENV_DIR"/lib/python*/site-packages/pkgconf/.bin/pkgconf)" "$TOOLS_BIN/pkg-config"

for tool in meson ninja pkg-config cmake; do
    printf '%-12s %s\n' $tool "$($tool --version | head -1)"
done
