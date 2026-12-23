#!/usr/bin/env bash
# User-side finalization, started automatically by the systemd user manager.
set -Eeuo pipefail

[[ "$EUID" -ne 0 ]] || { echo "Do not run as root." >&2; exit 1; }
readonly CONFIG="/etc/vantaos-installer.json"
[[ -r "$CONFIG" ]] || { echo "Missing $CONFIG" >&2; exit 1; }

mapfile -t settings < <(python3 - "$CONFIG" <<'PY'
import json
import shlex
import sys
with open(sys.argv[1], encoding="utf-8") as stream:
    config = json.load(stream)
for key in ("repo", "user", "home"):
    value = config.get(key)
    if not isinstance(value, str) or not value:
        raise SystemExit(f"Invalid installer setting: {key}")
    print(shlex.quote(value))
PY
)
(( ${#settings[@]} == 3 )) || { echo "Invalid installer configuration." >&2; exit 1; }
ROOT="${settings[0]}"
TARGET_USER="${settings[1]}"
TARGET_HOME="${settings[2]}"

[[ "$(id -un)" == "$TARGET_USER" ]] || { echo "Wrong user for VantaOS finalization." >&2; exit 1; }
[[ "$HOME" == "$TARGET_HOME" ]] || { echo "Unexpected HOME for VantaOS finalization." >&2; exit 1; }
[[ -f "$TARGET_HOME/.local/state/vantaos/root-install-complete" ]] || { echo "System installation is not complete yet." >&2; exit 1; }
[[ -d "$ROOT" ]] || { echo "VantaOS repository not found: $ROOT" >&2; exit 1; }

if [[ -f "$TARGET_HOME/.local/state/vantaos/user-install-complete" ]]; then
	systemctl --user disable vantaos-first-login.service || true
	exit 0
fi

echo "[VantaOS] Installation de la configuration utilisateur et des applications."
bash "$ROOT/tools/install-user.sh"
bash "$ROOT/dev/setup-env.sh"

touch "$TARGET_HOME/.local/state/vantaos/user-install-complete"
systemctl --user disable vantaos-first-login.service
echo "[VantaOS] Installation terminée. Déconnecte-toi puis reconnecte-toi à Hyprland."
