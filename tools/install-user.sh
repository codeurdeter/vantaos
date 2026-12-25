#!/usr/bin/env bash
set -euo pipefail
[[ $EUID -ne 0 ]] || exit 1
cd "$(dirname "$0")/.."
src=files/system
config=${XDG_CONFIG_HOME:-$HOME/.config}
backup="$HOME/.local/state/vantaos/original"
mkdir -p "$config/hypr" "$config/systemd/user" "$backup"
save() {
  local target=$1 relative
  relative=${target#"$HOME"/}
  if [[ -e "$target" || -L "$target" ]] && [[ ! -e "$backup/$relative" && ! -L "$backup/$relative" ]]; then
    mkdir -p "$(dirname "$backup/$relative")"
    cp -a -- "$target" "$backup/$relative"
  fi
}
# Leave identical files alone: rewriting hyprland.lua reloads the whole desktop.
put() { cmp -s "$1" "$2" && return 0; save "$2"; install -Dm644 "$1" "$2"; }
# Live mode (vanta-dev on) links this file to the sources; keep it.
[[ -f "$config/vanta/dev" ]] || put /etc/vanta/hyprland.lua "$config/hypr/hyprland.lua"
# Legacy configs can coexist; explicit Lua config is used by supported Hyprland.
# Do not delete the original session or personal data.
for f in user-dirs.conf user-dirs.dirs; do save "$config/$f"; done
/usr/local/bin/vanta-home
systemctl --user mask xdg-user-dirs-update.service
for f in "$src"/usr/lib/systemd/user/*.service "$src"/usr/lib/systemd/user/*.timer; do
  put "$f" "$config/systemd/user/$(basename "$f")"
done
systemctl --user daemon-reload
systemctl --user enable rclone-drive.service vanta-code.service
systemctl --user enable --now vanta-flatpak-update.timer
# VS Code opens in a tab of Chrome.
put "$src/usr/share/applications/com.microsoft.VSCode.desktop" "${XDG_DATA_HOME:-$HOME/.local/share}/applications/com.microsoft.VSCode.desktop"
mkdir -p "$config/foot" "$config/gtk-3.0" "$config/gtk-4.0"
for pair in "foot.ini:foot/foot.ini" "gtk-settings.ini:gtk-3.0/settings.ini" "gtk-settings.ini:gtk-4.0/settings.ini"; do
  from=${pair%%:*}; to=${pair#*:}
  [[ -e "$config/$to" ]] || install -Dm644 "/etc/vanta/$from" "$config/$to"
done
# Pictures open in imv, with the arrows for the others of their folder. (Once: another choice made later stays.)
if ! grep -qs '^image/png=' "$config/mimeapps.list"; then
  save "$config/mimeapps.list"
  xdg-mime default imv-dir.desktop image/{png,jpeg,webp,gif,svg+xml,avif,heif,heic,jxl,bmp,tiff,qoi,x-qoi}
fi
# Texts of every kind open in Mousepad, code and settings too; pages of the web stay in the browser.
if ! grep -qs '^text/plain=' "$config/mimeapps.list"; then
  save "$config/mimeapps.list"
  mapfile -t texts < <(grep '^text/' /usr/share/mime/types | grep -vx 'text/html')
  xdg-mime default org.xfce.mousepad.desktop "${texts[@]}" \
    application/{json,json5,ld+json,geo+json,xml,yaml,toml,sql,ecmascript,x-shellscript,x-csh,x-awk,x-m4,x-perl,x-php,x-ruby,x-powershell,x-bat,x-profile,x-subrip,x-gdscript,x-godot-project,x-godot-shader}
fi
# Windows are closed and placed from the bar: applications draw no buttons for that.
gsettings set org.gnome.desktop.wm.preferences button-layout ':' || true
[[ -e "$HOME/.tmux.conf" ]] || install -m644 /etc/vanta/tmux.conf "$HOME/.tmux.conf"
flatpak remote-add --user --if-not-exists flathub https://flathub.org/repo/flathub.flatpakrepo
mapfile -t apps < <(grep -Ev '^([[:space:]]*#|[[:space:]]*$)' packages/flatpaks.txt)
flatpak install --user --noninteractive -y flathub "${apps[@]}"
echo "Original user configs backed up in $backup"
