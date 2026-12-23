#!/usr/bin/env bash
# Start the resumable VantaOS installer. systemd handles all later boots.
set -Eeuo pipefail
ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"

die() { printf 'ERREUR : %s\n' "$*" >&2; exit 1; }
usage() {
	cat <<'EOF'
VantaOS — installation automatique Fedora 44 / Wayblue Hyprland.

Usage:
  ./install.sh         Lancer l'installation automatique.
  ./install.sh --check Afficher l'étape suivante sans rien modifier.
  ./install.sh --help  Afficher cette aide.

Lance cette commande une seule fois. Les étapes suivantes et les redémarrages
rpm-ostree sont gérés automatiquement par systemd.
EOF
}

case "${1:-}" in
	--help|-h) usage; exit 0 ;;
	--check) CHECK_ONLY=1 ;;
	"") CHECK_ONLY=0 ;;
	*) usage >&2; exit 2 ;;
esac

[[ "$EUID" -ne 0 ]] || die "Ne lance pas ce script en root."
[[ "$(uname -m)" == "x86_64" ]] || die "Cette installation nécessite Fedora x86_64."
for file in wayblue.lock packages/native.txt packages/development.txt packages/flatpaks.txt \
	files/system/etc/yum.repos.d/google-chrome.repo files/system/etc/yum.repos.d/vscode.repo \
	tools/installer-state.py tools/rpm-helpers.sh tools/installer-resume.sh tools/installer-user-setup.sh \
	tools/systemd/vantaos-installer-resume.service tools/systemd/vantaos-first-login.service; do
	[[ -f "$ROOT/$file" ]] || die "Fichier manquant dans le dépôt : $file"
done
for command in rpm rpm-ostree python3 sudo; do
	command -v "$command" >/dev/null 2>&1 || die "Commande requise absente : $command"
done

expected_release="$(tr -d '[:space:]' < "$ROOT/wayblue.lock")"
actual_release="$(rpm -E %fedora)"
[[ "$expected_release" =~ ^[0-9]+$ ]] || die "wayblue.lock est invalide."
[[ "$actual_release" == "$expected_release" ]] || die "VantaOS cible Fedora $expected_release, mais ce système est Fedora $actual_release. Aucun rebase ne sera tenté."

status_file="$(mktemp)"
trap 'rm -f "$status_file"' EXIT
rpm-ostree status --json > "$status_file" || die "Impossible de lire l'état rpm-ostree."
state="$(python3 "$ROOT/tools/installer-state.py" "$status_file")" || die "Impossible d'identifier le déploiement actif."
IFS=$'\t' read -r booted_origin staged_origin <<< "$state"

if (( CHECK_ONLY )); then
	if [[ "$staged_origin" != "-" ]]; then
		printf 'Un déploiement attend un redémarrage : %s\n' "$staged_origin"
	elif [[ "$booted_origin" == *"ostree-unverified-registry"* && "$booted_origin" == *"wayblueorg/hyprland"* ]]; then
		printf 'Prochaine étape : activation de l’image Wayblue signée.\n'
	elif [[ "$booted_origin" == *"wayblueorg/hyprland"* ]]; then
		printf 'Prochaine étape : installation des dépendances et de VantaOS.\n'
	elif [[ "$booted_origin" == *"sway-atomic"* || "$booted_origin" == *"sericea"* || "$booted_origin" == *"wayblueorg/sway"* ]]; then
		printf 'Prochaine étape : passage à Wayblue Hyprland.\n'
	else
		die "Système non pris en charge : $booted_origin"
	fi
	exit 0
fi

[[ -n "$booted_origin" ]] || die "Déploiement Fedora actif introuvable."
if [[ "$booted_origin" != *"wayblueorg/hyprland"* && "$booted_origin" != *"sway-atomic"* && "$booted_origin" != *"sericea"* && "$booted_origin" != *"wayblueorg/sway"* ]]; then
	die "Système non pris en charge : $booted_origin. Il faut Fedora Sway Atomic 44 ou Wayblue Hyprland."
fi

printf '\nVantaOS va installer Wayblue Hyprland, les dépendances, Vanta et les configurations.\n'
printf 'Le PC redémarrera automatiquement pendant les étapes rpm-ostree.\n'
printf 'Aucun formatage du disque ni suppression des fichiers personnels.\n'
[[ -t 0 ]] || die "Lance le script depuis un terminal interactif."
read -r -p "Lancer l’installation complète ? [o/N] " answer
case "$answer" in
	o|O|oui|Oui|OUI|y|Y|yes|Yes|YES) ;;
	*) printf 'Installation annulée.\n'; exit 0 ;;
esac

sudo -v
ensure_repo() {
	local source="$1" destination="$2"
	if sudo test -e "$destination"; then
		sudo cmp -s "$source" "$destination" || die "$destination existe avec un contenu différent. Fusionne-le manuellement avant de continuer."
	else
		sudo install -D -m 0644 "$source" "$destination"
	fi
}

printf '\n==> Préparation des dépôts Chrome et VS Code.\n'
ensure_repo "$ROOT/files/system/etc/yum.repos.d/google-chrome.repo" "/etc/yum.repos.d/google-chrome.repo"
ensure_repo "$ROOT/files/system/etc/yum.repos.d/vscode.repo" "/etc/yum.repos.d/vscode.repo"

printf '\n==> Installation du service de reprise automatique.\n'
config_tmp="$(mktemp)"
trap 'rm -f "$status_file" "$config_tmp"' EXIT
installer_user="$(id -un)"
installer_home="$(getent passwd "$installer_user" | cut -d: -f6)"
python3 - "$ROOT" "$installer_user" "$installer_home" "$expected_release" > "$config_tmp" <<'PY'
import json
import sys
json.dump({"repo": sys.argv[1], "user": sys.argv[2], "home": sys.argv[3], "release": sys.argv[4]}, sys.stdout)
sys.stdout.write("\n")
PY

sudo install -D -m 0644 "$config_tmp" /etc/vantaos-installer.json
sudo install -D -m 0755 "$ROOT/tools/installer-resume.sh" /usr/local/libexec/vantaos-installer-resume
sudo install -D -m 0644 "$ROOT/tools/systemd/vantaos-installer-resume.service" /etc/systemd/system/vantaos-installer-resume.service
sudo systemctl daemon-reload
sudo systemctl enable --now vantaos-installer-resume.service

printf '\nLe service d’installation est lancé.\n'
printf 'Il continuera automatiquement après les redémarrages et terminera la configuration à ta prochaine session.\n'
printf 'Pour suivre les étapes : journalctl -fu vantaos-installer-resume.service\n'
