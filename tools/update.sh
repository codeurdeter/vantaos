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
# The priority of the desktop, for the session that is already open.
for scope in $(loginctl list-sessions --no-legend | awk -v u="$uid" '$2==u {print "session-"$1".scope"}'); do
  systemctl set-property --runtime "$scope" CPUWeight=10000 IOWeight=1000 || true
done
chrt --reset-on-fork --rr --pid 1 "$(pgrep -o -u "$uid" -x Hyprland)" || true
for bar in $(pgrep -u "$uid" -f '^/usr/bin/qs -p .*/bar/shell.qml$|/vanta start$'); do
  for thread in /proc/"$bar"/task/*; do renice -n -11 -p "${thread##*/}" >/dev/null || true; done
done
unit=$home/.config/systemd/user/vantaos-first-login.service
if [[ -f $unit ]]; then runuser -u "$user" -- install -m644 tools/systemd/vantaos-first-login.service "$unit"; fi
echo 'VantaOS installed from sources.'
