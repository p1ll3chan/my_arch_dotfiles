#!/usr/bin/env bash

MODULE_DESCRIPTIONS[neovim]='Deploy Neovim config and optionally pre-sync plugins.'

module_neovim() {
  if ! command -v nvim >/dev/null 2>&1; then
    log_warn "Neovim is not installed; skipping plugin bootstrap."
    return 0
  fi

  if ((DRY_RUN)); then
    log_info "[dry-run] nvim --headless '+Lazy! sync' +qa"
    return 0
  fi

  nvim --headless '+Lazy! sync' +qa || log_warn "Neovim plugin bootstrap failed. Re-run manually after network is available."
}
