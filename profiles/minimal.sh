#!/usr/bin/env bash

PROFILE_DESCRIPTIONS[minimal]='Core BSPWM desktop, shell, terminal, and service units.'

profile_minimal() {
  append_unique SELECTED_STOW_PACKAGES \
    home-shell \
    home-git \
    home-xinit \
    xdg-dotfiles \
    xdg-alacritty \
    xdg-kitty \
    xdg-bspwm \
    xdg-systemd-user

  append_unique PACMAN_MANIFESTS \
    packages/pacman/base.txt \
    packages/pacman/bspwm.txt

  append_unique AUR_MANIFESTS packages/aur/bspwm.txt
  append_unique USER_SERVICES ArchUpdates.timer
  append_unique SELECTED_MODULES core
}
