#!/usr/bin/env bash

render_runtime_templates() {
  local local_env="$HOME/.config/dotfiles/local.env"
  if [[ -f "$local_env" ]]; then
    # shellcheck source=/dev/null
    source "$local_env"
    log_info "Loaded machine overrides from $local_env"
  fi

  export SYS_ADAPTER="${SYS_ADAPTER:-$(detect_ac_adapter)}"
  export SYS_BATTERY="${SYS_BATTERY:-$(detect_battery)}"
  export SYS_GRAPHICS_CARD="${SYS_GRAPHICS_CARD:-$(detect_backlight_device)}"
  export SYS_NETWORK_INTERFACE="${SYS_NETWORK_INTERFACE:-$(detect_default_interface)}"

  render_template "$TEMPLATES_DIR/bspwm/system.ini.tpl" "$HOME/.config/bspwm/config/system.ini"
}

render_template() {
  local template="$1"
  local target="$2"
  [[ -f "$template" ]] || die "Missing template: $template"

  mkdir -p "$(dirname "$target")"

  if ((DRY_RUN)); then
    log_info "[dry-run] render $template -> $target"
    return 0
  fi

  envsubst < "$template" > "$target"
}

detect_battery() {
  local candidate
  for candidate in /sys/class/power_supply/BAT*; do
    [[ -e "$candidate" ]] || continue
    basename "$candidate"
    return 0
  done
  printf 'BAT0\n'
}

detect_ac_adapter() {
  local candidate name
  for candidate in /sys/class/power_supply/*; do
    [[ -e "$candidate" ]] || continue
    name="$(basename "$candidate")"
    [[ "$name" == BAT* ]] && continue
    printf '%s\n' "$name"
    return 0
  done
  printf 'AC\n'
}

detect_backlight_device() {
  local candidate
  for candidate in /sys/class/backlight/*; do
    [[ -e "$candidate" ]] || continue
    basename "$candidate"
    return 0
  done
  printf 'intel_backlight\n'
}

detect_default_interface() {
  local iface
  if ! command -v ip >/dev/null 2>&1; then
    printf 'eth0\n'
    return 0
  fi

  iface=$(ip route show default 2>/dev/null | awk '/default/ {print $5; exit}' || true)
  printf '%s\n' "${iface:-eth0}"
}
