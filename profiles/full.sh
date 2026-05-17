#!/usr/bin/env bash

PROFILE_DESCRIPTIONS[full]='Minimal profile plus Neovim and general development tooling.'

profile_full() {
  profile_minimal

  append_unique SELECTED_STOW_PACKAGES xdg-nvim
  append_unique PACMAN_MANIFESTS packages/pacman/development.txt
  append_unique AUR_MANIFESTS packages/aur/development.txt
  append_unique SELECTED_MODULES development neovim
}
