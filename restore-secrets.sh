#!/usr/bin/env bash
# Run on the new NixOS as grim:  ./restore-secrets.sh /path/to/secrets.tar.age
# The passphrase is the one you saved in Proton Pass ("arch-backup secrets").
set -euo pipefail
ARCHIVE="${1:?path to secrets.tar.age}"
TMP=$(mktemp -d); trap 'rm -rf "$TMP"' EXIT

age -d "$ARCHIVE" | tar -x -C "$TMP"

# SSH keys
mkdir -p ~/.ssh && chmod 700 ~/.ssh
for k in git_me git_uni web-game-backend sentinel-ec2.pem uxn-backend.pem; do
  [ -f "$TMP/.ssh/$k" ] || continue
  install -m 600 "$TMP/.ssh/$k" ~/.ssh/"$k"
  # git_me/git_uni ask for their passphrase here
  [[ $k == *.pem ]] || ssh-keygen -y -f ~/.ssh/"$k" > ~/.ssh/"$k".pub
done

# aws + rclone config
install -Dm 600 "$TMP/.aws/config" ~/.aws/config
install -Dm 600 "$TMP/.config/rclone/rclone.conf" ~/.config/rclone/rclone.conf

# Wi-Fi / VPN profiles
if [ -d "$TMP/nm-connections" ]; then
  sudo install -m 600 -o root -g root "$TMP"/nm-connections/* /etc/NetworkManager/system-connections/
  sudo nmcli connection reload
fi

# Tailscale: same device identity as before, so no `tailscale up` needed
if [ -f "$TMP/tailscaled.state" ]; then
  sudo install -Dm 600 -o root -g root "$TMP/tailscaled.state" /var/lib/tailscale/tailscaled.state
  sudo systemctl restart tailscaled
  sleep 3; tailscale status | head -3 || true
fi

echo "Restored. Test with: ssh -T git@github-me && ssh -T git@github-uni"
echo "Then re-login: gh auth login (x2 accounts), claude, opencode, aws login"
