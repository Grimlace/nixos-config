#!/usr/bin/env bash
# First boot, as grim:  ~/nixos-config/restore.sh
# Secrets -> data -> GitHub logins -> dotfiles/Doom/flatpaks (bootstrap.sh).
set -euo pipefail
cd "$(dirname "$(realpath "$0")")"
BACKUP_REPO="Grimlace/arch-backup"

say() { printf '\n\033[1;34m==> %s\033[0m\n' "$*"; }

# ---------- GitHub logins (Grimlace for private repos, FireSouls25 for uni) ----------
say "GitHub accounts"
gh auth status --hostname github.com 2>&1 | grep -q 'account Grimlace' \
  || gh auth login --hostname github.com --git-protocol https --web
gh auth status --hostname github.com 2>&1 | grep -q 'account FireSouls25' \
  || { read -rp "Also log in FireSouls25 now? [Y/n] " a; [ "$a" = n ] \
       || gh auth login --hostname github.com --git-protocol https --web; }
gh auth switch --hostname github.com --user Grimlace 2>/dev/null || true

# ---------- backup: use ~/restore (from install.sh) or download it ----------
R=$(ls -d ~/restore/arch-backup-* 2>/dev/null | sort | tail -1 || true)
if [ -z "$R" ]; then
  say "No ~/restore found, downloading the latest backup"
  TAG=$(gh release list -R "$BACKUP_REPO" --limit 1 --json tagName -q '.[0].tagName')
  DL=$(mktemp -d)
  gh release download "$TAG" -R "$BACKUP_REPO" -D "$DL"
  cat "$DL"/*.zip.part* > "$DL/backup.zip"
  mkdir -p ~/restore && unzip -q "$DL/backup.zip" -d ~/restore && rm -rf "$DL"
  R=~/restore/$TAG
fi

say "Verifying $R"
(cd "$R" && sha256sum -c --quiet SHA256SUMS) && echo "all files OK"

say "Secrets (Proton Pass passphrase, then git_me / git_uni key passphrases)"
./restore-secrets.sh "$R/secrets.tar.age"

say "Data archives"
for f in "$R"/*.tar.zst; do echo "   $(basename "$f")"; tar -I zstd -xf "$f" -C ~; done

say "Dotfiles, Doom Emacs, flatpaks, user services"
./bootstrap.sh

cat <<EOF

All done. Log out and back in so niri + dux load the stowed config.
Still by hand: claude / opencode login, aws login, sudo tailscale up,
sign in to sites in Helium.
When everything works:  rm -rf ~/restore
EOF
