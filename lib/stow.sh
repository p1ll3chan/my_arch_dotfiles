#!/usr/bin/env bash

list_package_entries() {
  local package="$1"
  local package_dir="$STOW_DIR/$package"

  [[ -d "$package_dir" ]] || die "Unknown Stow package: $package"

  find "$package_dir" -mindepth 1 ! -type d -printf '%P\n' | sort
}

deploy_selected_stow_packages() {
  local package
  for package in "${SELECTED_STOW_PACKAGES[@]:-}"; do
    deploy_stow_package "$package"
  done
}

deploy_stow_package() {
  local package="$1"
  [[ -d "$STOW_DIR/$package" ]] || die "Missing Stow package: $package"

  # --no-folding keeps deployment explicit and avoids whole-directory symlink surprises.
  run stow --dir "$STOW_DIR" --target "$HOME" --restow --no-folding "$package"
}
