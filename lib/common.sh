#!/usr/bin/env bash

DRY_RUN=${DRY_RUN:-0}
ENABLE_FLATPAK=${ENABLE_FLATPAK:-0}
SKIP_BACKUP=${SKIP_BACKUP:-0}
CHANGE_DEFAULT_SHELL=${CHANGE_DEFAULT_SHELL:-0}
RUN_ID=${RUN_ID:-$(date +%Y%m%d-%H%M%S)}
STATE_DIR=${STATE_DIR:-"$REPO_ROOT/.state"}
LOG_DIR=${LOG_DIR:-"$STATE_DIR/logs"}
LOG_FILE=${LOG_FILE:-"$LOG_DIR/install-$RUN_ID.log"}
BACKUP_ROOT=${BACKUP_ROOT:-"$HOME/.local/share/dotfiles/backups"}
STOW_DIR=${STOW_DIR:-"$REPO_ROOT/stow"}
TEMPLATES_DIR=${TEMPLATES_DIR:-"$REPO_ROOT/templates"}

mkdir -p "$LOG_DIR"

CURRENT_BACKUP_DIR=""
PROFILE_NAME=""
declare -ag SELECTED_STOW_PACKAGES=()
declare -ag PACMAN_MANIFESTS=()
declare -ag AUR_MANIFESTS=()
declare -ag FLATPAK_MANIFESTS=()
declare -ag SELECTED_MODULES=()
declare -ag USER_SERVICES=()
declare -ag SYSTEM_SERVICES=()
declare -Ag PROFILE_DESCRIPTIONS=()
declare -Ag MODULE_DESCRIPTIONS=()

trap 'on_error ${LINENO} "$BASH_COMMAND" "$?"' ERR

init_runtime() {
  mkdir -p "$STATE_DIR" "$LOG_DIR"
  : > "$LOG_FILE"
  log_info "Run ID: $RUN_ID"
  log_info "Log file: $LOG_FILE"
}

on_error() {
  local line="$1"
  local cmd="$2"
  local code="$3"
  log_error "Failed at line $line with exit code $code while running: $cmd"
  exit "$code"
}

_timestamp() {
  date '+%Y-%m-%d %H:%M:%S'
}

_log() {
  local level="$1"
  shift
  printf '[%s] [%s] %s\n' "$(_timestamp)" "$level" "$*" | tee -a "$LOG_FILE" >&2
}

log_info() {
  _log INFO "$@"
}

log_warn() {
  _log WARN "$@"
}

log_error() {
  _log ERROR "$@"
}

die() {
  log_error "$@"
  exit 1
}

run() {
  if ((DRY_RUN)); then
    log_info "[dry-run] $*"
    return 0
  fi
  log_info "Running: $*"
  "$@"
}

run_root() {
  if ((DRY_RUN)); then
    log_info "[dry-run] sudo $*"
    return 0
  fi
  log_info "Running as root: $*"
  sudo "$@"
}

append_unique() {
  local array_name="$1"
  shift || true
  local -n target_array="$array_name"
  local item existing

  for item in "$@"; do
    [[ -n "$item" ]] || continue
    existing=0
    for current in "${target_array[@]:-}"; do
      if [[ "$current" == "$item" ]]; then
        existing=1
        break
      fi
    done
    ((existing)) || target_array+=("$item")
  done
}

require_command() {
  local cmd="$1"
  command -v "$cmd" >/dev/null 2>&1 || die "Missing required command: $cmd"
}

ensure_supported_platform() {
  [[ $(id -u) -ne 0 ]] || die "Run this installer as your normal user, not root."
  [[ -r /etc/os-release ]] || die "Cannot read /etc/os-release"

  local os_id="" os_like=""
  os_id=$(awk -F= '/^ID=/{gsub(/"/, "", $2); print $2}' /etc/os-release)
  os_like=$(awk -F= '/^ID_LIKE=/{gsub(/"/, "", $2); print $2}' /etc/os-release)

  if [[ "$os_id" != "manjaro" && "$os_id" != "arch" && "$os_like" != *arch* ]]; then
    die "This framework currently targets Arch-family systems. Detected: ID=$os_id ID_LIKE=$os_like"
  fi
}

print_summary() {
  log_info "Installation pipeline completed."
  [[ -n "$CURRENT_BACKUP_DIR" ]] && log_info "Backup snapshot: $CURRENT_BACKUP_DIR"
  log_info "Review machine overrides in ~/.config/dotfiles/local.env if you need per-host values."
}
