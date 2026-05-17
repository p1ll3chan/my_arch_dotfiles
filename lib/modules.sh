#!/usr/bin/env bash

load_modules() {
  local file
  for file in "$REPO_ROOT"/modules/*.sh; do
    [[ -e "$file" ]] || continue
    # shellcheck source=/dev/null
    source "$file"
  done
}

list_modules() {
  local module
  for module in "${!MODULE_DESCRIPTIONS[@]}"; do
    printf '%-18s %s\n' "$module" "${MODULE_DESCRIPTIONS[$module]}"
  done | sort
}

run_selected_modules() {
  local module fn
  for module in "${SELECTED_MODULES[@]:-}"; do
    fn="module_${module//-/_}"
    declare -F "$fn" >/dev/null 2>&1 || die "Unknown module: $module"
    log_info "Running module: $module"
    "$fn"
  done
}

enable_user_services() {
  local service
  for service in "${USER_SERVICES[@]:-}"; do
    run systemctl --user enable --now "$service"
  done
}
