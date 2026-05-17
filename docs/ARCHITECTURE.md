# Architecture

## Goals

This repository is structured as a personal provisioning framework, not a one-shot rice dump.
The design separates source-of-truth configuration from machine-local state and from installation logic.

## Source-of-truth layout

- `install.sh`: installer entrypoint and CLI.
- `lib/`: shared shell libraries for logging, package management, backup, Stow deployment, and templating.
- `modules/`: optional setup modules such as Docker, CUDA, Ollama, Neovim, and gaming.
- `profiles/`: opinionated profile composition for `minimal`, `full`, `ai-development`, and `gaming`.
- `packages/`: package manifests split by package manager and concern.
- `stow/`: deployable packages that map cleanly into `$HOME`.
- `templates/`: generated machine-specific files. These are rendered at install time.
- `scripts/`: maintenance helpers such as `sync-live-state.sh` and `check.sh`.
- `docs/`: architecture and migration notes.

## Stow package boundaries

The Stow packages are deliberately split by ownership boundary.

- `home-shell`: login shell entrypoint such as `.zshrc`.
- `home-git`: git identity and global git behavior.
- `home-xinit`: X session bootstrap.
- `xdg-bspwm`: BSPWM, helper scripts, Eww widgets, rice state, rofi themes, and WM-local runtime scripts.
- `xdg-alacritty`: Alacritty config.
- `xdg-kitty`: Kitty config.
- `xdg-nvim`: Neovim config.
- `xdg-systemd-user`: user services that should be versioned, not generated.
- `xdg-dotfiles`: documentation and local override scaffolding.

Why this split:
- WM-specific scripts stay with BSPWM because they have hard path coupling to `.config/bspwm`.
- generic user-level concerns stay separate so they can evolve independently.
- Stow packages remain small enough to restow, test, and migrate individually.

## Installer pipeline

1. Validate platform and initialize logging.
2. Load a profile and any additional modules.
3. Install package prerequisites for the framework itself.
4. Install pacman packages, then AUR packages, then optional Flatpaks.
5. Back up existing deployment targets into a timestamped snapshot.
6. Deploy Stow packages with `--no-folding` for explicit per-file symlinks.
7. Render machine-specific templates such as `system.ini`.
8. Run post-deploy modules such as Docker, Ollama, Neovim plugin bootstrap, or gaming service enablement.

## Backup strategy

Backups live under `~/.local/share/dotfiles/backups/<timestamp>`.

Each run stores:
- `files/`: the original filesystem payload moved out of the way before Stow deployment.
- `manifest.tsv`: source-to-backup mapping for deterministic restores.
- `latest`: symlink to the most recent snapshot.

Why move instead of copy:
- it preserves the original file exactly.
- it prevents Stow from adopting accidental drift.
- it makes restore logic cheap and deterministic.

## Symlink strategy

GNU Stow is the primary deployment mechanism.

Rules:
- use Stow for files that should exist under `$HOME` and remain git-managed.
- use generated templates for hardware-specific values.
- do not Stow generated cache files or service enablement symlinks.
- deploy with `--no-folding` to avoid hidden whole-directory symlink behavior.

## Configuration layering

There are three configuration classes.

### Editable in git

These are your long-lived source-of-truth files.

Examples:
- `.zshrc`
- `bspwmrc`
- Eww widgets
- rofi themes
- Kitty and Alacritty config
- Neovim config
- BSPWM helper scripts that define workflow behavior

### Generated

These should be produced by the installer or by the applications themselves.

Examples:
- `~/.config/bspwm/config/system.ini`
- `~/.config/bspwm/config/.first_run_done`
- `~/.config/zsh/zcompdump`
- `~/.config/zsh/zhistory`
- `~/.config/systemd/user/default.target.wants/*`
- runtime cache files and selection markers that are not stable between machines

### Templated

These should come from templates and local overrides because they depend on hardware or machine role.

Examples:
- monitor topology
- backlight device names
- battery and AC adapter names
- network interface names
- secrets or local paths

Use `~/.config/dotfiles/local.env` for overrides that should never enter git.

## Package management strategy

- `pacman`: core system packages and anything available in official Manjaro/Arch repositories.
- `paru`: AUR packages that are useful but not guaranteed stable enough to hardwire into pacman manifests.
- `flatpak`: optional desktop app layer for sandboxed GUI software.

The profiles describe policy; the manifests contain the package lists.
That separation makes it easy to swap packages without touching install logic.
