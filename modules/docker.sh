#!/usr/bin/env bash

MODULE_DESCRIPTIONS[docker]='Enable Docker and add the current user to the docker group.'

module_docker() {
  if ! command -v docker >/dev/null 2>&1; then
    log_warn "Docker is not installed; skipping service setup."
    return 0
  fi

  if getent group docker >/dev/null 2>&1; then
    run_root usermod -aG docker "$USER"
  fi

  run_root systemctl enable --now docker.service
  log_warn "Docker group membership changes require a new login session."
}
