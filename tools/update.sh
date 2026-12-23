#!/usr/bin/env bash
# Install the current VantaOS and Vanta sources on this machine: no download, no reboot.
# Started by "vanta-dev install". Usage as root: tools/update.sh VANTA_SOURCE_DIR
set -euo pipefail
[[ $EUID -eq 0 ]] || { echo 'Root required' >&2; exit 1; }
cd "$(dirname "$0")/.."
app=${1:?Pass the Vanta source directory}
uid=${PKEXEC_UID:-${SUDO_UID:?Start through pkexec or sudo}}
user=$(id -un "$uid") home=$(getent passwd "$uid" | cut -d: -f6)
bash tools/install-system.sh "$app"
install -m755 tools/installer-user-setup.sh /usr/local/libexec/vantaos-user-setup
# Earlier installers left these folders to root, so the user setup failed every minute.
for dir in "$home/.config/systemd" "$home/.config/systemd/user"; do
  [[ -d $dir && ! -L $dir ]] && chown -h "$uid:$(id -g "$uid")" "$dir"
done
unit=$home/.config/systemd/user/vantaos-first-login.service
if [[ -f $unit ]]; then runuser -u "$user" -- install -m644 tools/systemd/vantaos-first-login.service "$unit"; fi
echo 'VantaOS installed from sources.'
