#!/usr/bin/env bash

read_manifest() {
  local manifest="$1"
  [[ -f "$manifest" ]] || die "Missing manifest: $manifest"

  local line
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%%#*}"
    line="${line%$'\r'}"
    [[ -n "$line" ]] || continue
    printf '%s\n' "$line"
  done < "$manifest"
}

collect_manifest_packages() {
  local packages=()
  local manifest item

  for manifest in "$@"; do
    [[ -n "$manifest" ]] || continue
    while IFS= read -r item; do
      append_unique packages "$item"
    done < <(read_manifest "$REPO_ROOT/$manifest")
  done

  printf '%s\n' "${packages[@]:-}"
}
