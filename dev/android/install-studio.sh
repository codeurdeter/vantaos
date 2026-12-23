#!/usr/bin/env bash
set -euo pipefail
[[ $EUID -ne 0 && $# == 2 && "$2" =~ ^[0-9a-fA-F]{64}$ ]] || { echo 'Usage: install-studio.sh official-linux.tar.gz SHA256' >&2; exit 2; }
archive=$(realpath "$1")
printf '%s  %s\n' "$2" "$archive" | sha256sum -c -
dest="$HOME/.local/opt/android-studio"
[[ ! -e "$dest" ]] || { echo "Already installed at $dest; use Studio's updater."; exit 0; }
mkdir -p "$HOME/.local/opt" "$HOME/.local/share/applications"
tmp=$(mktemp -d "$HOME/.local/opt/.android-studio.XXXXXX")
trap 'rm -rf "$tmp"' EXIT
tar --extract --gzip --file "$archive" --directory "$tmp" --no-same-owner --no-same-permissions
[[ -x "$tmp/android-studio/bin/studio.sh" ]] || { echo 'Invalid archive'; exit 1; }
mv "$tmp/android-studio" "$dest"
cat > "$HOME/.local/share/applications/vanta-android-studio.desktop" <<'EOF'
[Desktop Entry]
Type=Application
Name=Android Studio
Exec=vanta-android-studio
Categories=Development;IDE;
Terminal=false
EOF
echo 'Launch vanta-android-studio and configure the SDK location to ~/.local/share/android/sdk.'
