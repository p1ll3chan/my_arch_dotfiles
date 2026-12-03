# p1ll3chan dotfiles

A personal Manjaro BSPWM provisioning framework built around GNU Stow, modular bash installers, profile-based package manifests, and machine-specific template rendering.

<p align="center">
  <img src="new_dotfile_intro.gif" alt="Demo animation" width="600" />
</p>



## One-command install (bspwm rice)

On a fresh Arch / Manjaro / Arch-based install (bare metal or VM), as your normal user:

```bash
bash <(curl -fsSL https://raw.githubusercontent.com/p1ll3chan/my_arch_dotfiles/main/RiceInstaller)
```

Flags: `--yes` (unattended), `--no-dm` (don't install LightDM, use `startx`), `--no-repos` (skip chaotic-aur / gh0stzk repos).
Existing configs are moved to `~/.RiceBackup/<timestamp>`, and a full log is written to `~/RiceInstaller-<timestamp>.log`.
In a VM the installer adds guest tools and switches picom to the `xrender` backend with vsync off.

## Keeping the repo in sync with `~/.config/bspwm`

Edit your live config in `~/.config/bspwm` as usual. The `dotfiles-autosync` user service mirrors it into `config/bspwm/` here a couple of seconds after each change, so you only need to commit and push:

```bash
scripts/autosync.sh --install    # one time: install + start the watcher service
scripts/autosync.sh              # manual one-shot sync
journalctl --user -u dotfiles-autosync -f   # see what it's doing
```

## Stow-based framework (advanced)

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
