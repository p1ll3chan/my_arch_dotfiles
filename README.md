# p1ll3chan dotfiles

A personal Manjaro BSPWM provisioning framework built around GNU Stow, modular bash installers, profile-based package manifests, and machine-specific template rendering.

<div align="center">
  <img src="desktop.png" alt="My Desktop" width="800"/>
</div>


## Quick start

```bash
cd ~/dotfiles
./install.sh --profile minimal
./install.sh --profile full
./install.sh --profile ai-development
./install.sh --profile gaming --flatpak
```

## What this replaces

The repository still contains the legacy gh0stzk-style layout for reference, but the new source-of-truth is:

- `stow/`
- `lib/`
- `modules/`
- `profiles/`
- `packages/`
- `templates/`
- `scripts/`

## Profiles

- `minimal`: core BSPWM desktop, shell, terminal, and systemd user units.
- `full`: minimal plus Neovim and general development tooling.
- `ai-development`: full plus Docker, Ollama, CUDA, and AI tooling.
- `gaming`: full plus gaming launchers and optional Flatpaks.

## Commands

```bash
./install.sh --list-profiles
./install.sh --list-modules
./install.sh --dry-run --profile full
./install.sh --restore latest
scripts/sync-live-state.sh
scripts/check.sh
```

## Design rules

- Source-of-truth configs live in `stow/`.
- Machine-specific files are rendered from `templates/`.
- Per-host overrides belong in `~/.config/dotfiles/local.env`.
- Existing targets are moved into timestamped backups before Stow deploys anything.
- GNU Stow handles symlink orchestration; ad-hoc `cp` installs are avoided.

## Documentation

- [Architecture](docs/ARCHITECTURE.md)
- [Migration](docs/MIGRATION.md)
- [Target Structure](docs/TARGET-STRUCTURE.md)
