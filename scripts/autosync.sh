#!/usr/bin/env bash
# Mirror live config directories into this repo.
#
#   scripts/autosync.sh            one-shot sync
#   scripts/autosync.sh --watch    keep running and sync on every change
#                                  (used by the dotfiles-autosync user service)
#   scripts/autosync.sh --install  install + start the user service
#   scripts/autosync.sh --uninstall
#
# Add more "live:repo" pairs to SYNC_PAIRS to mirror other configs.
set -uo pipefail

REPO_ROOT="$(cd "$(dirname "$(readlink -f "${BASH_SOURCE[0]}")")/.." && pwd)"

SYNC_PAIRS=(
    "$HOME/.config/bspwm:$REPO_ROOT/config/bspwm"
)

# Files that are runtime state / caches, never committed.
EXCLUDES=(
    --exclude '__pycache__/'
    --exclude '*.pyc'
    --exclude '.first_run_done'
    --exclude '*.swp' --exclude '*~'
)

SERVICE_NAME="dotfiles-autosync.service"
SERVICE_FILE="$HOME/.config/systemd/user/$SERVICE_NAME"

sync_all() {
    local pair src dst
    for pair in "${SYNC_PAIRS[@]}"; do
        src="${pair%%:*}"; dst="${pair#*:}"
        [ -d "$src" ] || { echo "[autosync] skip missing $src"; continue; }
        mkdir -p "$dst"
        # --delete keeps the repo an exact mirror (deleted files are recoverable from git).
        rsync -a --delete "${EXCLUDES[@]}" "$src/" "$dst/"
    done
}

watch_loop() {
    local sources=() pair
    for pair in "${SYNC_PAIRS[@]}"; do sources+=("${pair%%:*}"); done

    sync_all
    echo "[autosync] watching: ${sources[*]}"
    while :; do
        if command -v inotifywait >/dev/null 2>&1; then
            # Block until something changes (or 5 min pass, as a safety net).
            inotifywait -qq -r -t 300 -e modify,create,delete,move,attrib \
                --exclude '__pycache__' "${sources[@]}" 2>/dev/null
            sleep 2   # debounce bursts (e.g. theme switches touch many files)
        else
            sleep 10  # fallback polling when inotify-tools is missing
        fi
        sync_all
    done
}

install_service() {
    mkdir -p "$(dirname "$SERVICE_FILE")"
    cat > "$SERVICE_FILE" <<EOF
[Unit]
Description=Mirror live dotfiles into $REPO_ROOT

[Service]
ExecStart=$REPO_ROOT/scripts/autosync.sh --watch
Restart=on-failure
RestartSec=10

[Install]
WantedBy=default.target
EOF
    systemctl --user daemon-reload
    systemctl --user enable --now "$SERVICE_NAME"
    command -v inotifywait >/dev/null 2>&1 \
        || echo "Note: install inotify-tools for instant syncing (currently polling every 10s): sudo pacman -S inotify-tools"
    systemctl --user --no-pager status "$SERVICE_NAME" | head -5
}

uninstall_service() {
    systemctl --user disable --now "$SERVICE_NAME" 2>/dev/null
    rm -f "$SERVICE_FILE"
    systemctl --user daemon-reload
    echo "autosync service removed"
}

case "${1:-}" in
    --watch)     watch_loop ;;
    --install)   install_service ;;
    --uninstall) uninstall_service ;;
    "")          sync_all && echo "[autosync] done" ;;
    *)           sed -n '2,10p' "$0"; exit 1 ;;
esac
