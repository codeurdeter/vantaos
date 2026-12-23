#!/usr/bin/env bash
# Install VantaOS on an existing Wayblue Hyprland system; never build an image.
set -euo pipefail
cd "$(dirname "$0")"
root=$PWD
[[ $EUID -ne 0 ]] || { echo 'Run as your desktop user, not root.' >&2; exit 1; }
command -v rpm-ostree >/dev/null || { echo 'An rpm-ostree-based Fedora Atomic/Wayblue system is required.' >&2; exit 1; }
expected_release=$(tr -d '\\r\\n' < wayblue.lock)
actual_release=$(rpm -E %fedora)
[[ "$expected_release" =~ ^[0-9]+$ && "$actual_release" == "$expected_release" ]] || { echo "This VantaOS revision targets Fedora $expected_release (Wayblue upstream image-version). This system is Fedora $actual_release; do not rebase/install across mismatched major versions." >&2; exit 1; }
command -v Hyprland >/dev/null || { echo 'Install the upstream Wayblue Hyprland edition first.' >&2; exit 1; }
case "${1:-}" in
  ""|--packages-only|--config-only) ;;
  *) echo 'Usage: ./install.sh [--packages-only|--config-only]' >&2; exit 2;;
esac
# Keep upstream OS and update settings. Layer only missing native dependencies.
if [[ ${1:-} != --config-only ]]; then
  sudo install -Dm644 files/system/etc/yum.repos.d/google-chrome.repo /etc/yum.repos.d/google-chrome.repo
  sudo install -Dm644 files/system/etc/yum.repos.d/vscode.repo /etc/yum.repos.d/vscode.repo
  mapfile -t packages < <(grep -hEv '^([[:space:]]*#|[[:space:]]*$)' packages/native.txt packages/development.txt)
  missing=()
  for p in "${packages[@]}"; do rpm -q "$p" >/dev/null 2>&1 || missing+=("$p"); done
  if (( ${#missing[@]} )); then
    printf 'Missing native RPMs: %s\n' "${missing[*]}"
    sudo rpm-ostree install --idempotent "${missing[@]}"
    echo 'Reboot to activate the pending deployment, then run ./install.sh again.'
    exit 0
  fi
fi
[[ ${1:-} != --packages-only ]] || exit 0
version=$(rpm -q --qf '%{VERSION}' hyprland)
python3 - "$version" <<'PY'
import re,sys
m=re.match(r'\d+\.\d+(?:\.\d+)?',sys.argv[1])
if not m or tuple(map(int,m.group().split('.'))) < (0,57):
    raise SystemExit('Hyprland >=0.57 is required for the existing Lua configuration.')
PY
for cmd in google-chrome-stable code python3 openssl rclone flatpak podman; do
  command -v "$cmd" >/dev/null || { echo "Missing runtime: $cmd" >&2; exit 1; }
done
command -v qs >/dev/null || command -v quickshell >/dev/null || { echo 'Quickshell missing' >&2; exit 1; }
# Root-owned data lives in writable persistent paths, not immutable /usr.
vanta_src=$(mktemp -d)
trap 'rm -rf "$vanta_src"' EXIT
vanta_ref=$(tr -d '\r\n' < "$root/vanta.lock")
[[ "$vanta_ref" =~ ^[0-9a-f]{40}$ ]] || { echo 'Invalid Vanta lock'; exit 1; }
git -C "$vanta_src" init -q
git -C "$vanta_src" fetch --depth 1 https://github.com/codeurdeter/vanta.git "$vanta_ref"
git -C "$vanta_src" checkout -q --detach FETCH_HEAD
[[ "$(git -C "$vanta_src" rev-parse HEAD)" == "$vanta_ref" ]] || exit 1
sudo bash "$root/tools/install-system.sh" "$vanta_src"
bash "$root/tools/install-user.sh"
bash "$root/dev/setup-env.sh"
echo 'VantaOS configured. Log out and back into the existing Hyprland session.'
echo 'For Google Drive: rclone config (remote name google), then systemctl --user start rclone-drive.service.'
