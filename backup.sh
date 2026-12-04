#!/usr/bin/env bash
# Back up everything that isn't in git or reinstallable, as a few archives.
#
#   ./backup.sh                 -> ~/arch-backup-YYYY-MM-DD.zip  (one file, easy to move)
#   ./backup.sh --drive         -> same, then upload the zip to google-drive:backups/ and verify
#   ./backup.sh --github        -> same, then upload it (split in <2GB parts) as a release
#                                  of the PRIVATE repo Grimlace/arch-backup (install.sh pulls it)
#   ./backup.sh --github /mnt/x -> build it somewhere else (e.g. an external drive)
#
# Asks for: your sudo password (Wi-Fi profiles), then a NEW passphrase twice
# for secrets.tar.age -> save that passphrase in Proton Pass before typing it.
set -euo pipefail

if [ "$(id -u)" = 0 ]; then
  echo "Run as your user, not with sudo (it asks for sudo itself when needed)." >&2
  exit 1
fi

DRIVE=0; GITHUB=0
while [ "${1:-}" = "--drive" ] || [ "${1:-}" = "--github" ]; do
  [ "$1" = "--drive" ] && DRIVE=1
  [ "$1" = "--github" ] && GITHUB=1
  shift
done
BACKUP_REPO="Grimlace/arch-backup"   # private: data archives are NOT encrypted
STAMP="arch-backup-$(date +%F)"
OUT="${1:-$HOME/$STAMP}"
[ -n "${1:-}" ] && OUT="$OUT/$STAMP"
REMOTE="google-drive:backups/$STAMP"
AGE=(nix run nixpkgs#age --)

mkdir -p "$OUT"
cd ~
sudo -v

# ---------- 1. Secrets -> secrets.tar.age (passphrase-encrypted) ----------
# (no GPG private keys exist, .supabase is only telemetry, aws uses `aws login`)
SECRETS=(
  .ssh/git_me .ssh/git_uni .ssh/web-game-backend .ssh/sentinel-ec2.pem .ssh/uxn-backend.pem
  .aws/config .config/rclone/rclone.conf
)
SECRET_TMP=$(mktemp -d)
trap 'rm -rf "$SECRET_TMP"' EXIT
sudo cp -r /etc/NetworkManager/system-connections "$SECRET_TMP/nm-connections"
# Tailscale identity: the new install rejoins the tailnet as the same `lace` device, no login
sudo cp /var/lib/tailscale/tailscaled.state "$SECRET_TMP/tailscaled.state"
sudo chown -R "$USER" "$SECRET_TMP"
echo ">> secrets (enter the new passphrase twice)"
tar -c "${SECRETS[@]}" -C "$SECRET_TMP" nm-connections tailscaled.state | "${AGE[@]}" -p -o "$OUT/secrets.tar.age"

# ---------- 2. Data -> one .tar.zst per group ----------
EXCLUDES=(--exclude=node_modules --exclude=target --exclude=.venv --exclude=venv
          --exclude=__pycache__ --exclude=.next --exclude=dist --exclude=build
          --exclude=Cache --exclude='Code Cache' --exclude=GPUCache --exclude=.cache)

# pack NAME [extra tar args...] -- paths...
pack() {
  local name=$1; shift
  local extra=()
  while [ "$1" != "--" ]; do extra+=("$1"); shift; done; shift
  local paths=()
  for p in "$@"; do [ -e "$p" ] && paths+=("$p") || echo "   skip (missing): $p"; done
  [ ${#paths[@]} -eq 0 ] && return
  echo ">> $name"
  # some modpack files ship with mode 000; make our own files readable
  find "${paths[@]}" -user "$USER" ! -perm -u=r -exec chmod u+r {} + 2>/dev/null || true
  tar -I 'zstd -T0 -3' -cf "$OUT/$name.tar.zst" "${EXCLUDES[@]}" "${extra[@]}" "${paths[@]}"
}

pack minecraft -- ".local/share/PrismLauncher/instances/Raspberry Flavoured" mc-server

pack games -- .local/share/soh/Save .local/share/soh/shipofharkinian.json .local/share/soh/mods \
  .local/share/soh/SoHTimeSplitData.json oot

pack ai-agents --exclude=node_modules -- \
  .claude/CLAUDE.md .claude/settings.json .claude/skills .claude/plugins/known_marketplaces.json \
  .claude/projects .config/opencode .opencode .local/share/opencode/opencode.db .impeccable \
  .agents/.skill-lock.json .config/systemd/user

# dux shell (DMS) state: wallpaper, dock pins, weather location (config itself is in dotfiles)
pack dux-state -- .local/state/dms/session.json .local/state/dms/appusage.json

# Helium: skip ~900MB of site caches; keeps bookmarks, history, prefs, extensions, sessions
pack helium --exclude='Service Worker' --exclude=IndexedDB --exclude=WebStorage \
  --exclude='File System' --exclude='Shared Dictionary' --exclude=DawnWebGPUCache \
  --exclude=DawnGraphiteCache --exclude=GrShaderCache --exclude=ShaderCache \
  --exclude=component_crx_cache --exclude=CertificateRevocation --exclude=BrowserMetrics \
  --exclude=DeferredBrowserMetrics --exclude='Crash Reports' -- .config/net.imput.helium

# ---------- 3. This repo (so the installer works offline) + inventories ----------
git -C "$HOME/nixos-config" status --porcelain | grep -q . && \
  echo "   note: nixos-config has uncommitted changes; they are included in the copy"
cp -r "$HOME/nixos-config" "$OUT/nixos-config"
pacman -Qqe > "$OUT/pacman-explicit.txt"
flatpak list --app --columns=application > "$OUT/flatpaks.txt" || true
(cd "$OUT" && sha256sum ./*.tar.zst ./*.age ./*.txt > SHA256SUMS)

echo
du -sh "$OUT"/* | sort -h

# ---------- 4. One zip (stored, not recompressed: contents are already zstd/age) ----------
ZIP="$OUT.zip"
rm -f "$ZIP"
(cd "$(dirname "$OUT")" && zip -0 -r "$ZIP" "$(basename "$OUT")" >/dev/null)
rm -rf "$OUT"
echo "Backup: $ZIP ($(du -h "$ZIP" | cut -f1))"

# ---------- 5. Google Drive ----------
if [ "$DRIVE" = 1 ]; then
  echo ">> uploading to $REMOTE"
  rclone copy "$ZIP" "$REMOTE" --progress --drive-chunk-size 128M
  echo ">> verifying (checksums)"
  rclone check "$(dirname "$ZIP")" "$REMOTE" --one-way --include "$(basename "$ZIP")"
  echo "Uploaded and verified: $REMOTE"
fi

# ---------- 6. GitHub release (private repo) ----------
if [ "$GITHUB" = 1 ]; then
  export GH_TOKEN; GH_TOKEN=$(gh auth token --user Grimlace)
  if ! gh repo view "$BACKUP_REPO" >/dev/null 2>&1; then
    gh repo create "$BACKUP_REPO" --private --add-readme \
      --description "lace reinstall backup: encrypted secrets + data archives"
  fi
  [ "$(gh repo view "$BACKUP_REPO" --json visibility -q .visibility)" = PRIVATE ] \
    || { echo "$BACKUP_REPO is not private, refusing to upload" >&2; exit 1; }
  ZIPSUM=$(sha256sum "$ZIP" | cut -d' ' -f1)
  (cd "$(dirname "$ZIP")" && split -b 1900M -d "$(basename "$ZIP")" "$(basename "$ZIP").part")
  gh release delete "$STAMP" -R "$BACKUP_REPO" --yes --cleanup-tag 2>/dev/null || true
  echo ">> uploading to github.com/$BACKUP_REPO (release $STAMP)"
  gh release create "$STAMP" -R "$BACKUP_REPO" --title "$STAMP" \
    --notes "zip sha256: $ZIPSUM" "$ZIP".part*
  # verify: uploaded part sizes == local part sizes
  for f in "$ZIP".part*; do
    remote=$(gh release view "$STAMP" -R "$BACKUP_REPO" --json assets \
      -q ".assets[] | select(.name==\"$(basename "$f")\") | .size")
    [ "$remote" = "$(stat -c %s "$f")" ] || { echo "size mismatch: $f" >&2; exit 1; }
  done
  rm -f "$ZIP".part*
  echo "Uploaded and verified: github.com/$BACKUP_REPO/releases/tag/$STAMP"
fi

echo
echo "Next: on the NixOS ISO run install.sh (see README)."
