#!/usr/bin/env bash

ensure_base_dependencies() {
  require_command sudo
  require_command pacman
  require_command git

  local base_packages=(stow rsync base-devel gettext)
  local missing=()
  local pkg

  for pkg in "${base_packages[@]}"; do
    pacman -Q "$pkg" >/dev/null 2>&1 || missing+=("$pkg")
  done

  if ((${#missing[@]} > 0)); then
    # Arch-family systems should avoid partial upgrades, so bootstrap packages are installed with -Syu.
    run_root pacman -Syu --needed --noconfirm "${missing[@]}"
  fi
}

ensure_paru() {
  if command -v paru >/dev/null 2>&1; then
    return 0
  fi

  local build_dir
  build_dir="$(mktemp -d)"
  log_info "paru not found; building it from AUR in $build_dir"

  run git clone https://aur.archlinux.org/paru.git "$build_dir/paru"
  if ((DRY_RUN)); then
    return 0
  fi

  (
    cd "$build_dir/paru"
    run makepkg -si --noconfirm
  )
}

install_selected_packages() {
  install_pacman_packages
  install_aur_packages
  if ((ENABLE_FLATPAK)); then
    install_flatpak_packages
  fi
}

install_pacman_packages() {
  local packages=()
  local pkg

  while IFS= read -r pkg; do
    [[ -n "$pkg" ]] || continue
    append_unique packages "$pkg"
  done < <(collect_manifest_packages "${PACMAN_MANIFESTS[@]:-}")

  if ((${#packages[@]} == 0)); then
    log_info "No pacman packages selected."
    return 0
  fi

  run_root pacman -Syu --needed --noconfirm "${packages[@]}"
}

install_aur_packages() {
  local packages=()
  local pkg

  while IFS= read -r pkg; do
    [[ -n "$pkg" ]] || continue
    append_unique packages "$pkg"
  done < <(collect_manifest_packages "${AUR_MANIFESTS[@]:-}")

  if ((${#packages[@]} == 0)); then
    log_info "No AUR packages selected."
    return 0
  fi

  ensure_paru
  run paru -S --needed --noconfirm "${packages[@]}"
}

install_flatpak_packages() {
  local packages=()
  local pkg

  while IFS= read -r pkg; do
    [[ -n "$pkg" ]] || continue
    append_unique packages "$pkg"
  done < <(collect_manifest_packages "${FLATPAK_MANIFESTS[@]:-}")

  if ((${#packages[@]} == 0)); then
    log_info "Flatpak support enabled, but no Flatpak manifests were selected."
    return 0
  fi

  if ! pacman -Q flatpak >/dev/null 2>&1; then
    run_root pacman -S --needed --noconfirm flatpak
  fi

  if ((DRY_RUN)) && ! command -v flatpak >/dev/null 2>&1; then
    run flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
    run flatpak install -y flathub "${packages[@]}"
    return 0
  fi

  require_command flatpak

  if ! flatpak remotes --columns=name | grep -qx flathub; then
    run flatpak remote-add --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
  fi

  run flatpak install -y flathub "${packages[@]}"
}
