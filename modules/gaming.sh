#!/usr/bin/env bash

MODULE_DESCRIPTIONS[gaming]='Finalize gaming-related runtime setup.'

module_gaming() {
  if command -v systemctl >/dev/null 2>&1 && systemctl list-unit-files | grep -q '^bluetooth.service'; then
    run_root systemctl enable --now bluetooth.service
  fi
}
