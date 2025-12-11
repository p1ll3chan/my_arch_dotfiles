#!/bin/bash

echo "[+] Installing packages..."
sudo pacman -S --needed - < packages.txt

echo "[+] Installing dotfiles..."
stow --restow .

echo "[+] Fixing permissions for bspwm..."
chmod +x ~/.config/bspwm/bspwmrc
chmod -R +x ~/.config/bspwm/scripts/

echo "[+] Done! Log out & log in again."
