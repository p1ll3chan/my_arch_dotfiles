#!/usr/bin/env bash

MODULE_DESCRIPTIONS[core]='Finalize core desktop state, permissions, user services, and font cache.'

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

  # Disable global mpd service if running; use user-level mpd instead
  if systemctl is-enabled --quiet mpd.service 2>/dev/null; then
    run_root systemctl disable --now mpd.service
  fi
  run systemctl --user enable --now mpd.service 2>/dev/null || true

  # Rebuild font cache
  run fc-cache -rv

  # Update XDG user directories
  if command -v xdg-user-dirs-update >/dev/null 2>&1; then
    run xdg-user-dirs-update
  fi

  # Detect VM and adjust picom config if needed
  _adjust_picom_for_vm

  if [[ "$CHANGE_DEFAULT_SHELL" == "1" ]] && command -v zsh >/dev/null 2>&1; then
    if [[ "$SHELL" != "$(command -v zsh)" ]]; then
      run chsh -s "$(command -v zsh)" "$USER"
    fi
  fi
}

_adjust_picom_for_vm() {
  local picom_conf="$HOME/.config/bspwm/config/picom.conf"
  [[ -f "$picom_conf" ]] || return 0

  local virt
  virt=$(systemd-detect-virt 2>/dev/null || true)
  if [[ -n "$virt" && "$virt" != "none" ]]; then
    log_info "Virtual machine detected ($virt); adjusting picom to use xrender backend"
    if ((DRY_RUN)); then
      log_info "[dry-run] Would patch picom.conf for VM compatibility"
      return 0
    fi
    sed -i 's/^backend = .*/backend = "xrender";/' "$picom_conf"
    sed -i 's/^vsync = .*/vsync = false;/' "$picom_conf"
  fi
}
