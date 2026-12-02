#!/usr/bin/env bash
# install-ghostty.sh — set up Ghostty from these dotfiles. Linux and macOS.
#
#   ./install-ghostty.sh              link the config and the cursor shaders,
#                                     install Hack Nerd Font on macOS
#   ./install-ghostty.sh --dry-run    show what would happen, change nothing
#   ./install-ghostty.sh --force      replace differing files without asking
#   ./install-ghostty.sh --uninstall  remove the links, restore the backups
#
# ~/.config/ghostty/config and every shader in ghostty/shaders/ are symlinked,
# so editing them edits this repo. A real file in the way is backed up as
# <name>.bak-<timestamp> first, and one that differs from the repo's is never
# replaced without asking. Reload in Ghostty with Cmd+Shift+, afterwards.

set -euo pipefail

DOTFILES=$(cd "$(dirname "$0")" && pwd)
CONFIG_HOME="${XDG_CONFIG_HOME:-$HOME/.config}"
DST_DIR="$CONFIG_HOME/ghostty"
STAMP=$(date +%Y%m%d-%H%M%S)
DRY=0; FORCE=0; UNINSTALL=0

while [ $# -gt 0 ]; do
  case $1 in
    --dry-run)   DRY=1 ;;
    --force)     FORCE=1 ;;
    --uninstall) UNINSTALL=1 ;;
    -h|--help)   sed -n '2,/^$/p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
    *) echo "unknown option: $1" >&2; exit 1 ;;
  esac
  shift
done

say() { printf '  %s\n' "$*"; }
run() { if [ "$DRY" -eq 1 ]; then printf '  [dry-run] %s\n' "$*"; else "$@"; fi; }

# "src|dst" for the config and each shader.
pairs=("$DOTFILES/ghostty/config|$DST_DIR/config")
for f in "$DOTFILES"/ghostty/shaders/*.glsl; do
  pairs+=("$f|$DST_DIR/shaders/$(basename "$f")")
done

# Returns 1 when the file in the way was kept.
link() {
  local src=$1 dst=$2
  if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then say "ok    $dst"; return; fi
  if [ -e "$dst" ] && [ ! -L "$dst" ] && ! cmp -s "$dst" "$src"; then
    local n; n=$(diff "$dst" "$src" 2>/dev/null | grep -c '^[<>]' || true)
    say "DIFFERS  $dst  ($n lines vs the repo's copy)"
    if [ "$FORCE" -eq 1 ]; then say "         --force: replacing (backed up)"
    elif [ "$DRY" -eq 1 ]; then say "         would ask before replacing"
    elif [ -t 0 ]; then
      printf '         replace it? it is backed up either way [y/N] '
      local a; read -r a; case $a in [yY]*) ;; *) say "         kept"; return 1 ;; esac
    else
      say "         SKIPPED (not a terminal). Compare, then --force, or copy yours in:"
      say "           cp \"$dst\" \"$src\""
      return 1
    fi
  fi
  run mkdir -p "$(dirname "$dst")"
  if [ -e "$dst" ] || [ -L "$dst" ]; then
    run mv "$dst" "$dst.bak-$STAMP"; say "moved $dst -> $(basename "$dst").bak-$STAMP"
  fi
  run ln -s "$src" "$dst"
  say "link  $dst"
}

# ---------------------------------------------------------------- uninstall
if [ "$UNINSTALL" -eq 1 ]; then
  echo; echo "  removing the ghostty config links"; echo
  for pair in "${pairs[@]}"; do
    src=${pair%|*}; dst=${pair#*|}
    if [ -L "$dst" ] && [ "$(readlink "$dst")" = "$src" ]; then
      run rm "$dst"
      newest=$(ls -1dt "$dst".bak-* 2>/dev/null | head -1 || true)
      if [ -n "$newest" ]; then run mv "$newest" "$dst"; say "restored $dst"
      else say "removed  $dst"; fi
    else
      say "not ours  $dst"
    fi
  done
  echo; say "done"; echo; exit 0
fi

echo
echo "  ghostty dotfiles -> $DST_DIR   ($(uname -s))"
[ "$DRY" -eq 1 ] && echo "  DRY RUN — nothing will change"
echo

# ---------------------------------------------------------------- link
for pair in "${pairs[@]}"; do
  link "${pair%|*}" "${pair#*|}" || true
done

# ---------------------------------------------------------------- font
# The config asks for Hack Nerd Font Mono. On Linux install it from your
# distro or nerdfonts.com; Ghostty falls back to its built-in font without it.
if [ "$(uname -s)" = Darwin ] && command -v brew >/dev/null; then
  if brew list --cask font-hack-nerd-font >/dev/null 2>&1; then say "ok    font-hack-nerd-font"
  else run brew install --cask font-hack-nerd-font; fi
else
  say "note  install Hack Nerd Font yourself (the config uses Hack Nerd Font Mono)"
fi

if [ "$DRY" -eq 0 ] && command -v ghostty >/dev/null; then
  ghostty +validate-config && say "config is valid"
fi

echo
echo "  Done. Reload Ghostty with Cmd+Shift+, (shaders may need a restart)."
echo
