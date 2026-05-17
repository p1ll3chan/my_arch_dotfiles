# Migration Notes

## Current situation

Your repository already contains a legacy gh0stzk-style layout (`config/`, `home/`, `misc/`, `RiceInstaller`).
That layout is functional, but it mixes installation logic, upstream content, user modifications, and machine state.

The new framework does not delete that legacy tree yet.
It introduces a cleaner source-of-truth under `stow/`, `profiles/`, `modules/`, and `lib/` so you can migrate safely.

## Migration flow

1. Review the new package boundaries in `docs/ARCHITECTURE.md`.
2. Run `scripts/sync-live-state.sh` whenever you want to refresh the Stow packages from your active system.
3. Diff the synced packages before committing, especially for BSPWM helper scripts and theme assets.
4. Move more machine-specific files out of git over time and into templates or `local.env`.
5. Once the new installer is trusted, retire `RiceInstaller` and the old top-level `config/` tree.

## Files that should remain editable

Keep these in git and edit them directly:
- `.zshrc`
- `.gitconfig`
- `.xinitrc`
- `bspwmrc`
- `sxhkdrc`
- Eww widget definitions and styling
- rofi themes
- window manager helper scripts that define behavior
- Neovim config

## Files that should be generated

Do not version these unless you intentionally want their current state as a default:
- `.first_run_done`
- shell history
- zsh completion dumps
- systemd `*.wants/` symlinks
- app caches and lockfiles
- hardware inventory such as `system.ini`

## Files that should be templated

Template these when you want the repo to survive different laptops, GPUs, docks, or NIC names:
- `system.ini`
- monitor layout scripts
- host-specific shell exports
- local tokens and API endpoints

## Suggested next refactors

- Move generic helper scripts out of `.config/bspwm/bin` into `.local/bin` when they stop depending on BSPWM internals.
- Split wallpapers out of the BSPWM package once theme selection becomes metadata-driven instead of hard-path-driven.
- Add CI with `shellcheck` and `shfmt` after the repository shape stabilizes.
