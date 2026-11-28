#!/usr/bin/env bash

# Symlinks `diffs` into ~/.local/bin so it can be run from any terminal.
# The symlink points at this repo, so a `git pull` updates the command.
# Safe to re-run.

set -e

SRC="$(cd "$(dirname "$0")" && pwd)/diff-size.sh"
DEST="${DIFFS_INSTALL_DIR:-$HOME/.local/bin}"

chmod +x "$SRC"
mkdir -p "$DEST"
ln -sf "$SRC" "$DEST/diffs"

echo "Installed diffs into $DEST"
case ":$PATH:" in
    *":$DEST:"*) ;;
    *) echo "Note: $DEST is not on your PATH. Add this to your shell profile:"
       echo "  export PATH=\"$DEST:\$PATH\"" ;;
esac
