# Target Structure

## Two layers

The repository now has two structural views on purpose.

- `stow/`: the deployment layer you can use immediately.
- target normalized source layout: the cleaner long-term shape you should migrate toward as you decouple BSPWM runtime paths from repository organization.

The first layer exists so you can reinstall now.
The second layer exists so the repo does not stay trapped in the upstream gh0stzk shape forever.

## Immediate deployable layout

```text
stow/
  home-shell/
  home-git/
  home-xinit/
  xdg-dotfiles/
  xdg-alacritty/
  xdg-kitty/
  xdg-bspwm/
  xdg-nvim/
  xdg-systemd-user/
```

Use this while your scripts still assume fixed paths such as `.config/bspwm/bin` and `.config/bspwm/rices`.

## Long-term normalized layout

```text
sources/
  configs/
    bspwm/
    alacritty/
    kitty/
    nvim/
    zsh/
  scripts/
    bspwm/
    local-bin/
  themes/
    bspwm/
      emilia/
      andrea/
  wallpapers/
    bspwm/
  services/
    user/
  templates/
    bspwm/
    shell/
build/
  stow/
```

## Why keep both models in mind

- deployment wants filesystem fidelity.
- maintenance wants separation by concern.
- your current BSPWM stack is path-coupled, so forcing a clean source layout immediately would break working scripts.

## Recommended migration order

1. Keep using `stow/` as the live deployment boundary.
2. Extract generic scripts from `.config/bspwm/bin` into `.local/bin`.
3. Move rice metadata and previews into `sources/themes/`.
4. Move wallpaper assets into `sources/wallpapers/`.
5. Add an assembly step that builds `build/stow/` from `sources/`.
6. Point `install.sh` at `build/stow/` once the assembly path is stable.
