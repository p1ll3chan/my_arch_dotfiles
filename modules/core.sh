#!/usr/bin/env bash

MODULE_DESCRIPTIONS[core]='Finalize core desktop state, permissions, and user services.'

module_core() {
  if [[ -d "$HOME/.config/bspwm/bin" ]]; then
    run chmod +x "$HOME/.config/bspwm/bin"/*
  fi

  if [[ -d "$HOME/.config/bspwm/config/modules" ]]; then
    run chmod +x "$HOME/.config/bspwm/config/modules"/*.sh
  fi

  if [[ -f "$HOME/.config/bspwm/bspwmrc" ]]; then
    run chmod +x "$HOME/.config/bspwm/bspwmrc"
  fi

  enable_user_services

  if [[ "$CHANGE_DEFAULT_SHELL" == "1" ]] && command -v zsh >/dev/null 2>&1; then
    if [[ "$SHELL" != "$(command -v zsh)" ]]; then
      run chsh -s "$(command -v zsh)" "$USER"
    fi
  fi
}
