#!/usr/bin/env bash

MODULE_DESCRIPTIONS[ollama]='Enable the Ollama service for local LLM workloads.'

module_ollama() {
  if ! command -v ollama >/dev/null 2>&1; then
    log_warn "Ollama is not installed; skipping service setup."
    return 0
  fi

  run_root systemctl enable --now ollama.service
}
