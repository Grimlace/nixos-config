#!/usr/bin/env bash
# Run once as `grim` on the fresh NixOS after the first `nixos-rebuild switch`
# and after ./restore-secrets.sh (SSH keys + gh login needed for private repos).
set -euo pipefail

# 1. dotfiles via stow (unchanged workflow)
[ -d ~/.dotfiles ] || git clone --recurse-submodules https://github.com/Grimlace/my-dotfiles.git ~/.dotfiles
cd ~/.dotfiles
# `gh auth login` may have written a plain ~/.gitconfig; the stowed one replaces it
[ -L ~/.gitconfig ] || rm -f ~/.gitconfig
stow -Rv bash nushell fish starship kitty ghostty niri dms helix yazi bat \
         fastfetch images ssh git

# 2. Doom Emacs: config from its own private repo, framework from upstream
[ -d ~/.config/doom ] || git clone --recurse-submodules https://github.com/Grimlace/doom-config.git ~/.config/doom
if [ ! -d ~/.config/emacs ]; then
  git clone --depth 1 https://github.com/doomemacs/doomemacs ~/.config/emacs
  ~/.config/emacs/bin/doom install --no-config --env
fi
~/.config/emacs/bin/doom sync

# 3. Flatpaks
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user -y flathub org.vinegarhq.Sober org.vinegarhq.Vinegar

# 4. User services (restored from backup into ~/.config/systemd/user)
systemctl --user daemon-reload
systemctl --user enable --now hermes-gateway.service 2>/dev/null || true
