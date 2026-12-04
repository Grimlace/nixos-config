#!/usr/bin/env bash
# Usage: ./backup.sh /run/media/grim/EXTERNAL
# Saves only what isn't in git or reinstallable. Secrets end up in ONE
# passphrase-encrypted file (age); everything else is plain rsync.
set -euo pipefail
DEST="${1:?destination mount}/arch-backup-$(date +%F)"
mkdir -p "$DEST"
cd ~
AGE="nix run nixpkgs#age --"

# ---------- 1. Secrets -> secrets.tar.age (asks for a passphrase twice) ----------
# (no GPG private keys exist, .supabase is only telemetry, aws uses `aws login`)
SECRETS=(
  .ssh/git_me .ssh/git_uni .ssh/web-game-backend .ssh/sentinel-ec2.pem .ssh/uxn-backend.pem
  .aws/config .config/rclone/rclone.conf
)
sudo cat /dev/null # prompt for sudo up front
SECRET_TMP=$(mktemp -d)
sudo cp -r /etc/NetworkManager/system-connections "$SECRET_TMP/nm-connections"
sudo chown -R "$USER" "$SECRET_TMP"
tar -c "${SECRETS[@]}" -C "$SECRET_TMP" nm-connections | $AGE -p -o "$DEST/secrets.tar.age"
rm -rf "$SECRET_TMP"
echo "secrets -> $DEST/secrets.tar.age   (restore: age -d secrets.tar.age | tar -x -C ~)"

# ---------- 2. Plain data ----------
EXCLUDES=(--exclude node_modules --exclude target --exclude .venv --exclude venv
          --exclude __pycache__ --exclude .next --exclude dist --exclude build
          --exclude Cache --exclude 'Code Cache' --exclude GPUCache --exclude .cache)

# Helium: drop ~900MB of site caches (Service Worker, IndexedDB, WebStorage...).
# Keeps bookmarks, history, prefs, extensions + their settings, sessions.
HELIUM_EXCLUDES=(--exclude 'Service Worker' --exclude IndexedDB --exclude WebStorage
                 --exclude 'File System' --exclude 'Shared Dictionary' --exclude DawnWebGPUCache
                 --exclude DawnGraphiteCache --exclude GrShaderCache --exclude ShaderCache
                 --exclude component_crx_cache --exclude CertificateRevocation
                 --exclude BrowserMetrics --exclude DeferredBrowserMetrics --exclude 'Crash Reports')

RF=".local/share/PrismLauncher/instances/Raspberry Flavoured"
KEEP=(
  # Minecraft: whole instance (modpack + config + world "Splendid Shrubbery") and the server
  "$RF" mc-server
  # Ship of Harkinian: saves + settings + mods (+ ROM so you can regenerate oot.o2r)
  .local/share/soh/Save .local/share/soh/shipofharkinian.json .local/share/soh/mods
  .local/share/soh/SoHTimeSplitData.json oot
  # Warband native-Linux saves (20MB; Steam Cloud coverage for the Linux port is uncertain)
  .mbwarband
  # Claude Code: global settings/instructions/skills/plugins + per-project memory & sessions
  .claude/CLAUDE.md .claude/settings.json .claude/skills .claude/plugins/known_marketplaces.json
  .claude/projects
  # opencode: config (minus node_modules), impeccable skill/command, herdr plugin, session DB
  .config/opencode .opencode .local/share/opencode/opencode.db .impeccable
  # agent skills: only the lock file (reinstall with `npx skills add ...`)
  .agents/.skill-lock.json
  # misc config not in dotfiles
  .config/mise/config.toml .config/systemd/user
  # data
  Documents Pictures Videos org Projects sphere models Desktop
)

for p in "${KEEP[@]}"; do
  [ -e "$p" ] || { echo "skip (missing): $p"; continue; }
  rsync -aR --info=progress2 "${EXCLUDES[@]}" "./$p" "$DEST/"
done
rsync -aR --info=progress2 "${HELIUM_EXCLUDES[@]}" ./.config/net.imput.helium "$DEST/"

# ---------- 3. Inventories ----------
pacman -Qqe > "$DEST/pacman-explicit.txt"
flatpak list --app --columns=application > "$DEST/flatpaks.txt" || true
nix profile list > "$DEST/nix-profile.txt" || true
echo "Done -> $DEST"
echo "NOT included: Downloads (25G), zen, emulators, Steam-cloud games. Documents/ISO (6G) IS included."
echo "Note: Helium cookies won't decrypt on the new system (keyring-bound) -> expect to log in to sites again."
