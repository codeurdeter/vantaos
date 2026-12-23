#!/usr/bin/env bash
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo 'Root required'; exit 1; }
cd "$(dirname "$0")/.."
src=files/system
vanta_src=${1:?Pass the pinned Vanta source directory}
[[ -f "$vanta_src/core/bridge.py" && -f "$vanta_src/linux/start.sh" && -f "$vanta_src/extension/manifest.json" ]] || exit 1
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
for f in "$src"/usr/bin/vanta-* "$src"/usr/bin/install-hearthstone; do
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
install -d -m755 /usr/local/share/vanta/{core,linux,extension}
for part in core linux extension; do
  for f in "$vanta_src/$part/"*; do
    [[ -f "$f" ]] || continue
    mode=644; [[ "$f" == *.sh ]] && mode=755
    install -m "$mode" "$f" "/usr/local/share/vanta/$part/$(basename "$f")"
  done
done
# The part written in Rust, built beforehand by the user (cargo build --release in service/). The bar works without it.
if [[ -x "$vanta_src/service/target/release/vanta-service" ]]; then
  install -Dm755 "$vanta_src/service/target/release/vanta-service" /usr/local/share/vanta/bin/vanta-service
fi
# The desktop before the programs: weight of its session, and the right to a higher priority.
for f in etc/systemd/system/session-.scope.d/50-vanta.conf etc/security/limits.d/90-vanta.conf; do
  save "/$f"; install -Dm644 "$src/$f" "/$f"
done
systemctl daemon-reload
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
VANTA_CRX_KEY_FILE="$key" python3 "$vanta_src/tools/build_crx.py" "$vanta_src/extension" "$stage"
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
