#!/usr/bin/env bash

load_profiles() {
  local file
  for file in "$REPO_ROOT"/profiles/*.sh; do
    [[ -e "$file" ]] || continue
    # shellcheck source=/dev/null
    source "$file"
  done
}

list_profiles() {
  local profile
  for profile in "${!PROFILE_DESCRIPTIONS[@]}"; do
    printf '%-18s %s\n' "$profile" "${PROFILE_DESCRIPTIONS[$profile]}"
  done | sort
}

load_profile() {
  local profile="$1"
  local fn="profile_${profile//-/_}"

  declare -F "$fn" >/dev/null 2>&1 || die "Unknown profile: $profile"
  PROFILE_NAME="$profile"
  "$fn"
}
