#!/usr/bin/env bash
# Resumable installer: Fedora Sway Atomic 44 -> Wayblue Hyprland -> VantaOS.
set -Eeuo pipefail

ROOT="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "$ROOT"
readonly IMAGE="ghcr.io/wayblueorg/hyprland:latest"
readonly UNVERIFIED="ostree-unverified-registry:$IMAGE"
readonly SIGNED="ostree-image-signed:docker://$IMAGE"

die() { printf 'ERREUR : %s\n' "$*" >&2; exit 1; }
info() { printf '\n==> %s\n' "$*"; }

confirm() {
	local answer
	[[ -t 0 ]] || die "Lance le script depuis un terminal interactif."
	read -r -p "$1 [o/N] " answer
	case "$answer" in
		o|O|oui|Oui|OUI|y|Y|yes|Yes|YES) ;;
		*) printf 'Étape annulée. Aucun changement effectué.\n'; exit 0 ;;
	esac
}

reboot_prompt() {
	local answer
	printf '\nUn redémarrage est nécessaire pour continuer.\n'
	if [[ ! -t 0 ]]; then
		printf 'Exécute : sudo systemctl reboot\nPuis relance : cd "%s" && ./install.sh\n' "$ROOT"
		return
	fi
	read -r -p "Redémarrer maintenant ? [o/N] " answer
	case "$answer" in
		o|O|oui|Oui|OUI|y|Y|yes|Yes|YES) sudo systemctl reboot ;;
		*) printf 'Quand tu es prêt : sudo systemctl reboot\nPuis relance : cd "%s" && ./install.sh\n' "$ROOT" ;;
	esac
}

usage() {
	cat <<'EOF'
VantaOS — installation automatique depuis Fedora Sway Atomic 44.

Usage:
  ./install.sh         Installer Wayblue Hyprland puis VantaOS.
  ./install.sh --check Vérifier l'étape suivante sans rien modifier.
  ./install.sh --help  Afficher cette aide.

Après chaque redémarrage, relance simplement ./install.sh.
EOF
}

CHECK_ONLY=0
case "${1:-}" in
	--help|-h) usage; exit 0 ;;
	--check) CHECK_ONLY=1 ;;
	"") ;;
	*) usage >&2; exit 2 ;;
esac

[[ "$EUID" -ne 0 ]] || die "Ne lance pas ce script en root."
[[ "$(uname -m)" == "x86_64" ]] || die "Cette installation nécessite Fedora x86_64."

for file in wayblue.lock vanta.lock packages/native.txt packages/development.txt packages/flatpaks.txt \
	files/system/etc/yum.repos.d/google-chrome.repo files/system/etc/yum.repos.d/vscode.repo \
	tools/install-system.sh tools/install-user.sh tools/installer-state.py dev/setup-env.sh; do
	[[ -f "$ROOT/$file" ]] || die "Fichier manquant dans le dépôt : $file"
done
for command in rpm rpm-ostree python3 git sudo; do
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
[[ -n "$booted_origin" ]] || die "Déploiement Fedora actif introuvable."

if [[ "$staged_origin" != "-" ]]; then
	info "Un déploiement attend déjà un redémarrage."
	printf 'Déploiement préparé : %s\n' "$staged_origin"
	if (( CHECK_ONLY )); then
		printf 'Redémarre, puis relance ./install.sh.\n'
		exit 0
	fi
	reboot_prompt
	exit 0
fi

stage=""
if [[ "$booted_origin" == *"ostree-unverified-registry"* && "$booted_origin" == *"wayblueorg/hyprland"* ]]; then
	stage="signed-rebase"
elif [[ "$booted_origin" == *"wayblueorg/hyprland"* ]]; then
	stage="install"
elif [[ "$booted_origin" == *"sway-atomic"* || "$booted_origin" == *"sericea"* || "$booted_origin" == *"wayblueorg/sway"* ]]; then
	stage="initial-rebase"
else
	die "Système non pris en charge : $booted_origin. Il faut Fedora Sway Atomic $expected_release ou Wayblue Hyprland."
fi

if (( CHECK_ONLY )); then
	case "$stage" in
		initial-rebase) info "Étape 1 : passage de Sway Atomic à Wayblue Hyprland." ;;
		signed-rebase) info "Étape 2 : activation de l'image Wayblue signée." ;;
		install) info "Étape 3 : Wayblue Hyprland est actif ; installation de VantaOS." ;;
	esac
	printf 'Déploiement actif : %s\n' "$booted_origin"
	exit 0
fi

sudo -v
case "$stage" in
	initial-rebase)
		info "Étape 1/3 — préparation de Wayblue Hyprland."
		printf 'Le système va passer de Sway Atomic à Hyprland. Tes fichiers personnels ne sont pas supprimés.\n'
		confirm "Préparer le premier rebase Wayblue ?"
		sudo rpm-ostree rebase "$UNVERIFIED"
		reboot_prompt
		exit 0
		;;
	signed-rebase)
		info "Étape 2/3 — activation de l'image Wayblue signée."
		confirm "Préparer le rebase vers l'image Wayblue signée ?"
		sudo rpm-ostree rebase "$SIGNED"
		reboot_prompt
		exit 0
		;;
esac

[[ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]] || die "Ouvre un terminal dans ta session Wayblue Hyprland."
command -v Hyprland >/dev/null 2>&1 || die "Hyprland est absent."
hyprland_version="$(rpm -q --qf '%{VERSION}' hyprland 2>/dev/null || true)"
python3 - "$hyprland_version" <<'PY' || die "Hyprland 0.57 minimum est requis."
import re, sys
match = re.match(r"(\d+)\.(\d+)", sys.argv[1])
if not match or tuple(map(int, match.groups())) < (0, 57):
    raise SystemExit(1)
PY

ensure_repo() {
	local source="$1" destination="$2"
	if sudo test -e "$destination"; then
		sudo cmp -s "$source" "$destination" || die "$destination existe avec un contenu différent. Fusionne-le manuellement avant de continuer."
	else
		sudo install -D -m 0644 "$source" "$destination"
	fi
}

info "Vérification des dépôts Chrome et VS Code."
ensure_repo "$ROOT/files/system/etc/yum.repos.d/google-chrome.repo" "/etc/yum.repos.d/google-chrome.repo"
ensure_repo "$ROOT/files/system/etc/yum.repos.d/vscode.repo" "/etc/yum.repos.d/vscode.repo"

mapfile -t packages < <(grep -hEv '^([[:space:]]*#|[[:space:]]*$)' "$ROOT/packages/native.txt" "$ROOT/packages/development.txt")
(( ${#packages[@]} > 0 )) || die "Aucun paquet RPM trouvé."
missing=()
for package in "${packages[@]}"; do
	[[ "$package" =~ ^[A-Za-z0-9._+-]+$ ]] || die "Nom de paquet invalide : $package"
	rpm -q -- "$package" >/dev/null 2>&1 || missing+=("$package")
done

if (( ${#missing[@]} > 0 )); then
	info "Installation de ${#missing[@]} paquets RPM."
	printf '  - %s\n' "${missing[@]}"
	confirm "Installer ces dépendances ?"
	sudo rpm-ostree install --idempotent "${missing[@]}" || die "Échec de rpm-ostree. Lis l'erreur ci-dessus ; VantaOS n'a pas encore modifié ta session."
	printf 'Les dépendances sont préparées.\n'
	reboot_prompt
	exit 0
fi

for command in google-chrome-stable code flatpak podman rclone tailscale openssl; do
	command -v "$command" >/dev/null 2>&1 || die "Commande requise absente après installation : $command"
done
if ! command -v qs >/dev/null 2>&1 && ! command -v quickshell >/dev/null 2>&1; then
	die "Quickshell est absent."
fi

vanta_ref="$(tr -d '[:space:]' < "$ROOT/vanta.lock")"
[[ "$vanta_ref" =~ ^[0-9a-f]{40}$ ]] || die "vanta.lock ne contient pas un SHA Git valide."
info "Téléchargement de la version Vanta verrouillée."
vanta_src="$(mktemp -d)"
trap 'rm -rf "$vanta_src" "$status_file"' EXIT
git -C "$vanta_src" init -q
git -C "$vanta_src" fetch --depth 1 https://github.com/codeurdeter/vanta.git "$vanta_ref"
git -C "$vanta_src" checkout -q --detach FETCH_HEAD
[[ "$(git -C "$vanta_src" rev-parse HEAD)" == "$vanta_ref" ]] || die "La révision Vanta téléchargée ne correspond pas à vanta.lock."

info "Installation des composants système VantaOS."
sudo bash "$ROOT/tools/install-system.sh" "$vanta_src"
info "Installation des applications et de la configuration utilisateur."
bash "$ROOT/tools/install-user.sh"
info "Configuration de l'environnement de développement."
bash "$ROOT/dev/setup-env.sh"

printf '\nVantaOS est installé.\n'
printf 'Déconnecte-toi puis reconnecte-toi à Hyprland pour charger la configuration.\n'
printf 'Les anciennes configurations sont sauvegardées dans ~/.local/state/vantaos/original et /var/lib/vantaos/original.\n'
printf 'Google Drive : lance rclone config, crée un remote nommé google, puis démarre rclone-drive.service.\n'
