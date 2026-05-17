#!/usr/bin/env bash

PROFILE_DESCRIPTIONS[gaming]='Full profile plus gaming launchers and runtime tools.'

profile_gaming() {
  profile_full

  append_unique PACMAN_MANIFESTS packages/pacman/gaming.txt
  append_unique AUR_MANIFESTS packages/aur/gaming.txt
  append_unique FLATPAK_MANIFESTS packages/flatpak/gaming.txt
  append_unique SELECTED_MODULES gaming
}
