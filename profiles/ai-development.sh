#!/usr/bin/env bash

PROFILE_DESCRIPTIONS[ai-development]='Full profile plus local AI, CUDA, Docker, and Ollama tooling.'

profile_ai_development() {
  profile_full

  append_unique PACMAN_MANIFESTS \
    packages/pacman/ai.txt \
    packages/pacman/cuda.txt
  append_unique AUR_MANIFESTS packages/aur/ai.txt
  append_unique SELECTED_MODULES docker ollama cuda
}
