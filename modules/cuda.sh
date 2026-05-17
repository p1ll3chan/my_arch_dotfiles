#!/usr/bin/env bash

MODULE_DESCRIPTIONS[cuda]='Install CUDA-related packages and verify that NVIDIA hardware is present.'

module_cuda() {
  if command -v lspci >/dev/null 2>&1 && ! lspci | grep -qi 'nvidia'; then
    log_warn "CUDA module selected, but no NVIDIA adapter was detected via lspci."
  fi
}
