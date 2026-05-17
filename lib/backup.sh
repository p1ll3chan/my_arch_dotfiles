#!/usr/bin/env bash

backup_selected_targets() {
  if ((SKIP_BACKUP)); then
    log_warn "Skipping backups because --skip-backup was requested."
    return 0
  fi

  CURRENT_BACKUP_DIR="$BACKUP_ROOT/$RUN_ID"
  if ((DRY_RUN)); then
    log_info "[dry-run] backup snapshot would be created at $CURRENT_BACKUP_DIR"
  else
    mkdir -p "$CURRENT_BACKUP_DIR/files"
    : > "$CURRENT_BACKUP_DIR/manifest.tsv"
  fi

  local package
  for package in "${SELECTED_STOW_PACKAGES[@]:-}"; do
    backup_package_targets "$package"
  done

  if (( ! DRY_RUN )); then
    ln -sfn "$CURRENT_BACKUP_DIR" "$BACKUP_ROOT/latest"
  fi
}

backup_package_targets() {
  local package="$1"
  local rel target source

  while IFS= read -r rel; do
    [[ -n "$rel" ]] || continue
    target="$HOME/$rel"
    source="$STOW_DIR/$package/$rel"
    backup_target_if_needed "$target" "$source"
  done < <(list_package_entries "$package")
}

backup_target_if_needed() {
  local target="$1"
  local source="$2"
  local source_real target_real backup_path

  [[ -e "$target" || -L "$target" ]] || return 0

  source_real=$(readlink -f "$source")
  target_real=$(readlink -f "$target" 2>/dev/null || true)

  if [[ -n "$target_real" && "$target_real" == "$source_real" ]]; then
    return 0
  fi

  if ((DRY_RUN)); then
    backup_path="$CURRENT_BACKUP_DIR/files/${target#$HOME/}"
    log_info "[dry-run] backing up $target -> $backup_path"
  else
    backup_path="$CURRENT_BACKUP_DIR/files/${target#$HOME/}"
    mkdir -p "$(dirname "$backup_path")"
    mv "$target" "$backup_path"
    printf '%s\t%s\n' "$target" "$backup_path" >> "$CURRENT_BACKUP_DIR/manifest.tsv"
  fi
}

restore_backup() {
  local request="$1"
  local backup_dir="$request"

  if [[ "$request" == "latest" ]]; then
    backup_dir="$BACKUP_ROOT/latest"
  fi

  [[ -e "$backup_dir" ]] || die "Backup snapshot not found: $request"
  backup_dir=$(readlink -f "$backup_dir")
  [[ -f "$backup_dir/manifest.tsv" ]] || die "Invalid backup snapshot: $backup_dir"

  log_info "Restoring backup snapshot from $backup_dir"

  local target backup
  while IFS=$'\t' read -r target backup; do
    [[ -n "$target" && -n "$backup" ]] || continue
    if ((DRY_RUN)); then
      log_info "[dry-run] restore $backup -> $target"
      continue
    fi
    rm -rf "$target"
    mkdir -p "$(dirname "$target")"
    mv "$backup" "$target"
  done < "$backup_dir/manifest.tsv"
}
