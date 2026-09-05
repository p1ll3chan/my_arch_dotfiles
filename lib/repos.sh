#!/usr/bin/env bash

GH0STZK_REPO_URL="http://gh0stzk.github.io/pkgs/x86_64"
GH0STZK_REPO_SECTION="[gh0stzk-dotfiles]
SigLevel = Optional TrustAll
Server = $GH0STZK_REPO_URL"

CHAOTIC_AUR_KEY="3056513887B78AEB"
CHAOTIC_AUR_KEYRING_URL="https://raw.githubusercontent.com/chaotic-aur/keyring/main/chaotic-aur.gpg"
CHAOTIC_AUR_SECTION="[chaotic-aur]
Include = /etc/pacman.d/chaotic-mirrorlist"

add_gh0stzk_repo() {
  if grep -q '^\[gh0stzk-dotfiles\]' /etc/pacman.conf 2>/dev/null; then
    log_info "gh0stzk-dotfiles repo already present in pacman.conf"
    return 0
  fi

  log_info "Adding gh0stzk-dotfiles repository to pacman.conf"
  run_root bash -c "printf '%s\n' '' '$GH0STZK_REPO_SECTION' >> /etc/pacman.conf"
  run_root pacman -Sy --noconfirm
}

add_chaotic_repo() {
  if grep -q '^\[chaotic-aur\]' /etc/pacman.conf 2>/dev/null; then
    log_info "chaotic-aur repo already present in pacman.conf"
    return 0
  fi

  log_info "Adding chaotic-aur repository to pacman.conf"

  if ((DRY_RUN)); then
    log_info "[dry-run] Would import chaotic-aur GPG key and add repo section"
    return 0
  fi

  local keyring_dir="/etc/pacman.d"
  local keyring_file="$keyring_dir/chaotic-aur.gpg"

  # Import the GPG key
  if ! pacman-key --list-keys "$CHAOTIC_AUR_KEY" &>/dev/null; then
    log_info "Importing chaotic-aur GPG key"
    run curl -fsSL "$CHAOTIC_AUR_KEYRING_URL" | run_root pacman-key --add - 2>/dev/null || true
    run_root pacman-key --lsign-key "$CHAOTIC_AUR_KEY" 2>/dev/null || true
  fi

  # Install chaotic-keyring and mirrorlist if available
  if run_root pacman -S --needed --noconfirm chaotic-keyring chaotic-mirrorlist 2>/dev/null; then
    log_info "Installed chaotic-keyring and chaotic-mirrorlist"
  else
    log_warn "chaotic-keyring/chaotic-mirrorlist not available, adding repo section directly"
    # Fallback: manually add the repo section
    if [[ ! -f "$keyring_dir/chaotic-mirrorlist" ]]; then
      printf '%s\n' "Server = https://chaotic.cx/chaotic-aur/\$arch" | run_root tee "$keyring_dir/chaotic-mirrorlist" >/dev/null
    fi
  fi

  run_root bash -c "printf '%s\n' '' '$CHAOTIC_AUR_SECTION' >> /etc/pacman.conf"
  run_root pacman -Sy --noconfirm
}

ensure_repos() {
  if ((ENABLE_GH0STZK_REPOS)); then
    log_info "Configuring custom repositories..."
    add_gh0stzk_repo
    add_chaotic_repo
  fi
}
