#!/usr/bin/env bash
# Root-side state machine. systemd runs this after each boot until complete.
set -Eeuo pipefail

[[ "$EUID" -eq 0 ]] || { echo "Must run as root." >&2; exit 1; }
readonly CONFIG="/etc/vantaos-installer.json"
[[ -r "$CONFIG" ]] || { echo "Missing $CONFIG" >&2; exit 1; }

mapfile -t settings < <(python3 - "$CONFIG" <<'PY'
import json
import sys
with open(sys.argv[1], encoding="utf-8") as stream:
    config = json.load(stream)
for key in ("repo", "user", "home", "release"):
    value = config.get(key)
    if not isinstance(value, str) or not value:
        raise SystemExit(f"Invalid installer setting: {key}")
    print(value)
PY
)
(( ${#settings[@]} == 4 )) || { echo "Invalid installer configuration." >&2; exit 1; }
ROOT="${settings[0]}"
TARGET_USER="${settings[1]}"
TARGET_HOME="${settings[2]}"
EXPECTED_RELEASE="${settings[3]}"

log() { printf '\n[VantaOS] %s\n' "$*"; }
fail() { log "ERREUR : $*"; exit 1; }
reboot() {
	local pending
	pending=$(vanta_pending_deployment) || fail "Impossible de vérifier le déploiement."
	[[ "$pending" == yes ]] || fail "Aucun nouveau déploiement préparé. Aucun redémarrage demandé."
	log "Cette étape est prête. Redémarrage automatique."
	systemctl reboot
}

[[ -d "$ROOT" ]] || fail "Dépôt introuvable : $ROOT"
[[ -f "$ROOT/wayblue.lock" && -f "$ROOT/vanta.lock" ]] || fail "Le dépôt VantaOS est incomplet."
source "$ROOT/tools/rpm-helpers.sh"
[[ "$(rpm -E %fedora)" == "$EXPECTED_RELEASE" ]] || fail "Cette configuration cible Fedora $EXPECTED_RELEASE."
id "$TARGET_USER" >/dev/null 2>&1 || fail "Compte utilisateur introuvable : $TARGET_USER"
[[ "$(getent passwd "$TARGET_USER" | cut -d: -f6)" == "$TARGET_HOME" ]] || fail "Le HOME configuré ne correspond pas au compte utilisateur."

status_file="$(mktemp)"
trap 'rm -f "$status_file"' EXIT
rpm-ostree status --json > "$status_file" || fail "Impossible de lire rpm-ostree status."
state="$(python3 "$ROOT/tools/installer-state.py" "$status_file")" || fail "Déploiement rpm-ostree illisible."
IFS=$'\t' read -r booted_origin staged_origin <<< "$state"

if [[ "$staged_origin" != "-" ]]; then
	log "Un nouveau déploiement est en attente : $staged_origin"
	reboot
	exit 0
fi

if [[ "$booted_origin" == *"ostree-unverified-registry"* && "$booted_origin" == *"wayblueorg/hyprland"* ]]; then
	log "Activation de l'image Wayblue signée."
	rpm-ostree rebase "ostree-image-signed:docker://ghcr.io/wayblueorg/hyprland:latest"
	reboot
	exit 0
fi

if [[ "$booted_origin" == *"sway-atomic"* || "$booted_origin" == *"sericea"* || "$booted_origin" == *"wayblueorg/sway"* ]]; then
	log "Passage de Fedora Sway Atomic à Wayblue Hyprland."
	rpm-ostree rebase "ostree-unverified-registry:ghcr.io/wayblueorg/hyprland:latest"
	reboot
	exit 0
fi

[[ "$booted_origin" == *"wayblueorg/hyprland"* ]] || fail "Déploiement non pris en charge : $booted_origin"

log "Vérification des dépendances RPM."
mapfile -t packages < <(grep -hEv '^([[:space:]]*#|[[:space:]]*$)' "$ROOT/packages/native.txt" "$ROOT/packages/development.txt")
(( ${#packages[@]} > 0 )) || fail "Aucun paquet RPM trouvé."
missing=()
for package in "${packages[@]}"; do
	[[ "$package" =~ ^[A-Za-z0-9._+-]+$ ]] || fail "Nom de paquet invalide : $package"
	vanta_package_present "$package" || missing+=("$package")
done

if (( ${#missing[@]} > 0 )); then
	log "Installation de ${#missing[@]} dépendances RPM."
	printf '  - %s\n' "${missing[@]}"
	rpm-ostree install --idempotent "${missing[@]}"
	reboot
	exit 0
fi

log "Toutes les dépendances RPM sont présentes."
for cmd in wget node npm google-chrome-stable cargo python3 openssl rclone flatpak podman; do
  command -v "$cmd" >/dev/null || fail "Commande absente : $cmd"
done
command -v qs >/dev/null || command -v quickshell >/dev/null || fail "Quickshell absent."
vanta_ref="$(tr -d '[:space:]' < "$ROOT/vanta.lock")"
[[ "$vanta_ref" =~ ^[0-9a-f]{40}$ ]] || fail "vanta.lock est invalide."

vanta_src="$(mktemp -d)"
trap 'rm -rf "$vanta_src" "$status_file"' EXIT
git -C "$vanta_src" init -q
git -C "$vanta_src" fetch --depth 1 https://github.com/codeurdeter/vanta.git "$vanta_ref"
git -C "$vanta_src" checkout -q --detach FETCH_HEAD
[[ "$(git -C "$vanta_src" rev-parse HEAD)" == "$vanta_ref" ]] || fail "La révision Vanta ne correspond pas à vanta.lock."

log "Installation des composants système VantaOS."
log "Construction du service de la barre."
(cd "$vanta_src/service" && CARGO_HOME="$vanta_src/.cargo" cargo build --release --locked)
bash "$ROOT/tools/install-system.sh" "$vanta_src"

uid="$(id -u "$TARGET_USER")"
group="$(id -gn "$TARGET_USER")"
user_unit_dir="$TARGET_HOME/.config/systemd/user"
user_wants="$user_unit_dir/default.target.wants"
state_dir="$TARGET_HOME/.local/state/vantaos"

install -D -o root -g root -m 0755 "$ROOT/tools/installer-user-setup.sh" /usr/local/libexec/vantaos-user-setup
# install -d only gives the last directory to the user, so name every level.
install -d -o "$TARGET_USER" -g "$group" -m 0755 "$TARGET_HOME/.config" "$TARGET_HOME/.config/systemd" "$user_unit_dir" "$user_wants" "$TARGET_HOME/.local" "$TARGET_HOME/.local/state" "$state_dir"
install -o root -g root -m 0644 "$ROOT/tools/systemd/vantaos-first-login.service" "$user_unit_dir/vantaos-first-login.service"
ln -sfn ../vantaos-first-login.service "$user_wants/vantaos-first-login.service"
chown "$TARGET_USER:$group" "$user_unit_dir/vantaos-first-login.service"
touch "$state_dir/root-install-complete"
chown "$TARGET_USER:$group" "$state_dir/root-install-complete"

systemctl disable vantaos-installer-resume.service
log "Installation système terminée. La configuration utilisateur démarrera automatiquement à la prochaine ouverture de session."

if [[ -S "/run/user/$uid/bus" ]]; then
	runuser -u "$TARGET_USER" -- env HOME="$TARGET_HOME" XDG_RUNTIME_DIR="/run/user/$uid" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" systemctl --user daemon-reload || true
	runuser -u "$TARGET_USER" -- env HOME="$TARGET_HOME" XDG_RUNTIME_DIR="/run/user/$uid" DBUS_SESSION_BUS_ADDRESS="unix:path=/run/user/$uid/bus" systemctl --user start vantaos-first-login.service || true
fi

log "Étape système terminée."
