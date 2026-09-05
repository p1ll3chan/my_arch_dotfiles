#!/usr/bin/env bash
set -Eeuo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
export REPO_ROOT

source "$REPO_ROOT/lib/common.sh"
source "$REPO_ROOT/lib/manifest.sh"
source "$REPO_ROOT/lib/profiles.sh"
source "$REPO_ROOT/lib/packages.sh"
source "$REPO_ROOT/lib/repos.sh"
source "$REPO_ROOT/lib/backup.sh"
source "$REPO_ROOT/lib/stow.sh"
source "$REPO_ROOT/lib/templates.sh"
source "$REPO_ROOT/lib/modules.sh"

usage() {
  cat <<'USAGE'
Usage: ./install.sh [options]

Options:
  --profile <name>       Installation profile: minimal, full, ai-development, gaming
  --module <name>        Append an extra module. Repeatable.
  --gh0stzk-repos        Enable gh0stzk-dotfiles and chaotic-aur custom pacman repos.
  --flatpak              Enable Flatpak package installation for the selected profile.
  --dry-run              Print actions without mutating the system.
  --skip-backup          Do not back up existing targets before deployment.
  --restore <path|latest>
                         Restore a backup snapshot and exit.
  --list-profiles        Show available profiles.
  --list-modules         Show available modules.
  -h, --help             Show this help text.
USAGE
}

PROFILE="minimal"
RESTORE_REQUEST=""
ENABLE_GH0STZK_REPOS=${ENABLE_GH0STZK_REPOS:-0}
declare -a EXTRA_MODULES=()

while (($# > 0)); do
  case "$1" in
    --profile)
      shift
      PROFILE="${1:-}"
      [[ -n "$PROFILE" ]] || die "Missing value for --profile"
      ;;
    --module)
      shift
      EXTRA_MODULES+=("${1:-}")
      [[ -n "${EXTRA_MODULES[-1]}" ]] || die "Missing value for --module"
      ;;
    --gh0stzk-repos)
      ENABLE_GH0STZK_REPOS=1
      ;;
    --flatpak)
      ENABLE_FLATPAK=1
      ;;
    --dry-run)
      DRY_RUN=1
      ;;
    --skip-backup)
      SKIP_BACKUP=1
      ;;
    --restore)
      shift
      RESTORE_REQUEST="${1:-}"
      [[ -n "$RESTORE_REQUEST" ]] || die "Missing value for --restore"
      ;;
    --list-profiles)
      init_runtime
      load_profiles
      list_profiles
      exit 0
      ;;
    --list-modules)
      init_runtime
      load_modules
      list_modules
      exit 0
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      die "Unknown option: $1"
      ;;
  esac
  shift
done

init_runtime
load_profiles
load_modules

if [[ -n "$RESTORE_REQUEST" ]]; then
  restore_backup "$RESTORE_REQUEST"
  exit 0
fi

ensure_supported_platform
load_profile "$PROFILE"
append_unique SELECTED_MODULES "${EXTRA_MODULES[@]}"

log_info "Profile: $PROFILE"
if ((${#SELECTED_STOW_PACKAGES[@]} > 0)); then
  log_info "Stow packages: ${SELECTED_STOW_PACKAGES[*]}"
fi
if ((${#SELECTED_MODULES[@]} > 0)); then
  log_info "Modules: ${SELECTED_MODULES[*]}"
fi

ensure_base_dependencies
ensure_repos
install_selected_packages
backup_selected_targets
deploy_selected_stow_packages
render_runtime_templates
run_selected_modules
print_summary
