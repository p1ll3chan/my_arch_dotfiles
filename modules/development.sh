#!/usr/bin/env bash

MODULE_DESCRIPTIONS[development]='Apply developer-focused environment setup.'

module_development() {
  run mkdir -p "$HOME/Projects" "$HOME/Projects/personal" "$HOME/Projects/scratch"

  if command -v git >/dev/null 2>&1 && command -v git-lfs >/dev/null 2>&1; then
    run git lfs install --skip-repo
  fi
}
