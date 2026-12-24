#!/usr/bin/env bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo 'Root required'; exit 1; }
cd "$(dirname "$0")/.."
src=files/system
vanta_src=${1:?Pass the pinned Vanta source directory}
vanta=$vanta_src/target/release/vanta
[[ -x "$vanta" ]] || { echo "Build it first: cargo build --release --locked in $vanta_src" >&2; exit 1; }
[[ -f "$vanta_src/bar/shell.qml" && -f "$vanta_src/extension/manifest.json" ]] || exit 1
# Do not overwrite pre-existing commands/config belonging to other projects.
install -d /usr/local/bin /usr/local/share/vanta-bar /etc/vanta /var/lib/vantaos
chmod 700 /var/lib/vantaos
backup=/var/lib/vantaos/original
install -d -m700 "$backup"
save() {
  local target=$1 original="$backup$1"
  if [[ ! -e "$original" && ! -L "$original" && ( -e "$target" || -L "$target" ) ]]; then
    install -d -m700 "$(dirname "$original")"
    cp -a -- "$target" "$original"
  fi
}
for f in "$src"/usr/bin/vanta-* "$src"/usr/bin/install-hearthstone "$src"/usr/bin/code; do
  name=$(basename "$f")
  target="/usr/local/bin/$name"
  save "$target"
  # Preserve executable paths in the source while relocating for Atomic.
  sed -e 's@/usr/share/vanta-bar@/usr/local/share/vanta-bar@g' \
      -e 's@/usr/share/vanta-tab-bridge@/usr/local/share/vanta-tab-bridge@g' "$f" > "$target.tmp"
  chmod 755 "$target.tmp"; mv -fT "$target.tmp" "$target"
done
for f in "$src"/usr/share/vanta-bar/*; do
  target=/usr/local/share/vanta-bar/$(basename "$f")
  save "$target"; install -m644 "$f" "$target"
done
for f in "$src"/etc/vanta/*; do
  target=/etc/vanta/$(basename "$f")
  save "$target"; install -m644 "$f" "$target"
done
# Install the pinned independent application.
app=/usr/local/share/vanta
install -d -m755 "$app"/{bin,bar/parts,bar/pages}
for part in . parts pages; do install -m644 "$vanta_src/bar/$part/"*.* "$app/bar/$part/"; done
# The program that starts it and does the rest, built beforehand.
install -m755 "$vanta" "$app/bin/vanta"
# What earlier versions had put there.
rm -rf -- "$app/linux" "$app/core" "$app/extension" "$app/bin/vanta-service"
# The desktop before the programs: weight of its session, and the right to a higher priority.
for f in etc/systemd/system/session-.scope.d/50-vanta.conf etc/security/limits.d/90-vanta.conf etc/systemd/system/vanta-warm.service etc/systemd/system/vanta-watts.service etc/udev/rules.d/99-vanta-watts.rules; do
  save "/$f"; install -Dm644 "$src/$f" "/$f"
done
systemctl daemon-reload
systemctl enable vanta-warm.service
systemctl enable --now vanta-watts.service
udevadm control --reload
# When the Wi-Fi comes, a script of NetworkManager asks to reload the network disks (iSCSI). That request waits until the
# network is complete, and the login screen waited behind it: five seconds. Without such a disk the script is not needed.
if [[ -z $(ls -A /var/lib/iscsi/nodes 2>/dev/null) && ! -e /etc/NetworkManager/dispatcher.d/04-iscsi ]]; then
  ln -sfn /dev/null /etc/NetworkManager/dispatcher.d/04-iscsi
fi
# French console keyboard; Hyprland separately configures XKB for graphical sessions.
save /etc/vconsole.conf
install -Dm644 "$src/etc/vconsole.conf" /etc/vconsole.conf
# Permanent extension identity is local to this machine, not a CI secret.
key=/var/lib/vantaos/chrome.key
umask 077
if [[ ! -s "$key" ]]; then
  tmp=$(mktemp /var/lib/vantaos/chrome.XXXXXX)
  openssl genpkey -algorithm RSA -pkeyopt rsa_keygen_bits:2048 -out "$tmp"
  mv -fT "$tmp" "$key"
fi
chmod 600 "$key"
openssl rsa -in "$key" -check -noout >/dev/null
stage=$(mktemp -d)
trap 'rm -rf "$stage"' EXIT
VANTA_CRX_KEY_FILE="$key" "$vanta" pack "$vanta_src/extension" "$stage"
chmod -R a+rX "$stage"
chmod 755 "$stage"
install -d -m755 /usr/local/share/vanta-tab-bridge
cp -a "$stage/." /usr/local/share/vanta-tab-bridge/
policy=/etc/opt/chrome/policies/managed/vanta-os.json
save "$policy"
install -Dm644 "$stage/policy.json" "$policy"
# Chrome stays ready in the background when its last window is closed.
install -Dm644 "$src/etc/opt/chrome/policies/managed/vanta-chrome.json" /etc/opt/chrome/policies/managed/vanta-chrome.json
# French AZERTY for the login screen and consoles; Hyprland also sets ctrl:nocaps.
save /etc/X11/xorg.conf.d/00-keyboard.conf
save /etc/vconsole.conf
localectl --no-convert set-x11-keymap fr pc105 "" ctrl:nocaps
localectl --no-convert set-keymap fr
# Keep upstream OS updates, firewall, SSH, display manager and power daemon unchanged.
# Tailscale is a normal service; no authentication is performed here.
systemctl enable --now tailscaled.service
