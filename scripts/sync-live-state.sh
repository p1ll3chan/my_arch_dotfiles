#!/usr/bin/env bash
set -Eeuo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
SOURCE_HOME="${1:-$HOME}"

log() {
  printf '[sync] %s\n' "$*"
}

sync_file() {
  local source="$1"
  local target="$2"

  [[ -f "$source" ]] || {
    log "skip missing file: $source"
    return 0
  }

  mkdir -p "$(dirname "$target")"
  cp "$source" "$target"
  log "file  $source -> $target"
}

sync_dir() {
  local source="$1"
  local target="$2"
  shift 2

  [[ -d "$source" ]] || {
    log "skip missing directory: $source"
    return 0
  }

  mkdir -p "$target"
  rsync -a --delete "$@" "$source/" "$target/"
  log "dir   $source -> $target"
}

sync_file "$SOURCE_HOME/.zshrc" "$REPO_ROOT/stow/home-shell/.zshrc"
sync_file "$SOURCE_HOME/.gitconfig" "$REPO_ROOT/stow/home-git/.gitconfig"
sync_file "$SOURCE_HOME/.xinitrc" "$REPO_ROOT/stow/home-xinit/.xinitrc"

sync_dir "$SOURCE_HOME/.config/alacritty" "$REPO_ROOT/stow/xdg-alacritty/.config/alacritty"
sync_dir "$SOURCE_HOME/.config/kitty" "$REPO_ROOT/stow/xdg-kitty/.config/kitty"
sync_dir "$SOURCE_HOME/.config/bspwm" "$REPO_ROOT/stow/xdg-bspwm/.config/bspwm" \
  --exclude 'config/.first_run_done' \
  --exclude 'config/system.ini' \
  --exclude 'config/.sys'

sync_dir "$SOURCE_HOME/.config/nvim" "$REPO_ROOT/stow/xdg-nvim/.config/nvim" \
  --exclude '.nvimlog'

mkdir -p "$REPO_ROOT/stow/xdg-systemd-user/.config/systemd/user"
sync_file "$SOURCE_HOME/.config/systemd/user/ArchUpdates.service" "$REPO_ROOT/stow/xdg-systemd-user/.config/systemd/user/ArchUpdates.service"
sync_file "$SOURCE_HOME/.config/systemd/user/ArchUpdates.timer" "$REPO_ROOT/stow/xdg-systemd-user/.config/systemd/user/ArchUpdates.timer"
