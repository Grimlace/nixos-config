#!/usr/bin/env bash
# Run once as `grim` on the fresh NixOS after the first `nixos-rebuild switch`
# and after ./restore-secrets.sh (SSH keys + gh login needed for private repos).
set -euo pipefail

# 1. dotfiles via stow (unchanged workflow)
[ -d ~/.dotfiles ] || git clone --recurse-submodules https://github.com/Grimlace/my-dotfiles.git ~/.dotfiles
cd ~/.dotfiles
stow -Rv bash nushell fish starship kitty ghostty niri dms helix nvim yazi bat \
         fastfetch tmux images mise ssh git

# 2. Doom Emacs: config from its own private repo, framework from upstream
[ -d ~/.config/doom ] || git clone --recurse-submodules https://github.com/Grimlace/doom-config.git ~/.config/doom
if [ ! -d ~/.config/emacs ]; then
  git clone --depth 1 https://github.com/doomemacs/doomemacs ~/.config/emacs
  ~/.config/emacs/bin/doom install --no-config --env
fi
~/.config/emacs/bin/doom sync

# 3. mise toolchains (node, go, rust, zig, odin, uv, ...)
mise install

# 4. Flatpaks
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak install --user -y flathub org.vinegarhq.Sober org.vinegarhq.Vinegar

# 5. User services (restored from backup into ~/.config/systemd/user)
systemctl --user daemon-reload
systemctl --user enable --now hermes-gateway.service 2>/dev/null || true
