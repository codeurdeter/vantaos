# VantaOS

Configuration personnelle de Wayblue Hyprland : un bureau minimaliste orienté navigateur, développement, création et jeux. Fedora et Wayblue assurent la maintenance du système ; VantaOS fournit les configurations et scripts locaux.

**Pas d'image système personnalisée, pas de serveur de compilation, pas de secrets GitHub.** L'application [Vanta](https://github.com/codeurdeter/vanta) est développée séparément ; `vanta.lock` fixe la révision utilisée par cette configuration.

## Installation

### 1. Installer Fedora Sway Atomic 44 (ISO de départ)

**Attention à la version : Wayblue Hyprland est actuellement construit sur Fedora 44.** Le fichier amont `recipes/recipe-hyprland.yml` indique `image-version: 44`. La page Fedora actuelle peut proposer Sway Atomic 45 : ne prends pas cette ISO pour ensuite rebaser vers l'image Wayblue 44. Les versions majeures doivent correspondre.

Télécharge l'ISO Fedora Sway Atomic 44 archivée (ancien nom du spin : Sericea) :

- [ISO Fedora Sway Atomic 44 x86_64 — serveur de téléchargement Fedora](https://download.fedoraproject.org/pub/fedora/linux/releases/44/Sericea/x86_64/iso/Fedora-Sericea-ostree-x86_64-44-1.7.iso)
- [Répertoire miroir de Fedora 44](https://fedora.c3sl.ufpr.br/linux/releases/44/Sericea/x86_64/iso/)
- [Recette Wayblue Hyprland — version Fedora utilisée](https://github.com/wayblueorg/wayblue/blob/live/recipes/recipe-hyprland.yml)

Vérifie l'ISO en comparant son SHA-256 à la somme publiée par Fedora :

```bash
echo 'acc7de2abc966a3a934a2aaff77f0dec76a2550019b0183bd0be001e3160cdf0  Fedora-Sericea-ostree-x86_64-44-1.7.iso' | sha256sum -c -
```

Pour une vérification complète de la chaîne de confiance, télécharge aussi le fichier `Fedora-Sericea-44-1.7-x86_64-CHECKSUM` et les certificats OpenPGP Fedora depuis le répertoire officiel, puis vérifie la signature avec `gpgv` avant d'utiliser la somme.

Crée une clé USB bootable avec Fedora Media Writer ou un outil équivalent, démarre le PC dessus et installe Fedora Sway Atomic 44. **Sauvegarde tes données avant : l'installation peut effacer le disque.** Connecte-toi à Internet après l'installation.

Si tu as déjà installé Fedora Sway Atomic 45, **ne lance pas le rebase ci-dessous** : réinstalle la base 44 ou attends que Wayblue publie une image Fedora 45. La recette Wayblue et l'image publiée peuvent évoluer ; vérifie toujours la version amont avant de changer de version.

### 2. Vérifier la version et passer à Wayblue Hyprland

Dans le terminal de Fedora Sway Atomic fraîchement installé, vérifie la version :

```bash
rpm -E %fedora
```

Elle doit afficher `44`. Si elle affiche une autre version, arrête-toi : ne mélange pas une base Fedora 45 avec l'image Wayblue Fedora 44.

Premier rebase (phase d'amorçage de la confiance ; l'image n'est pas encore vérifiée par la politique de signature locale) :

```bash
sudo rpm-ostree rebase ostree-unverified-registry:ghcr.io/wayblueorg/hyprland:latest
sudo reboot
```

Après le redémarrage, ouvre un terminal dans Wayblue Hyprland, vérifie encore `rpm -E %fedora` (doit afficher `44`), puis active le canal signé :

```bash
sudo rpm-ostree rebase ostree-image-signed:docker://ghcr.io/wayblueorg/hyprland:latest
sudo reboot
```

Vérifie le résultat :

```bash
rpm-ostree status
```

Tu dois maintenant être sur Wayblue Hyprland. Les deux redémarrages ne sont pas optionnels : le premier provisionne la configuration de signature et le compte SDDM requis par Wayblue. Les images Wayblue sont annoncées comme bêta.

### 3. Appliquer VantaOS

Prérequis : Wayblue Hyprland avec rpm-ostree et Hyprland >= 0.57 (API Lua), compte utilisateur avec sudo. Exécuter depuis la session de l'utilisateur, pas en root.

```bash
git clone https://github.com/codeurdeter/vantaos.git
cd vantaos
./install.sh
```

Si des RPM manquent, le script ajoute les dépôts officiels de Chrome et VS Code et prépare une nouvelle génération locale via rpm-ostree. Redémarrer puis relancer `./install.sh`. Après application des configurations, fermer la session et se reconnecter à Hyprland.

Options : `--packages-only` (dépendances natives) et `--config-only` (configuration sans nouvelle transaction RPM).

## Logiciels

### Fournis par Wayblue

Inventaire indicatif issu des recettes amont, et non d'une inspection de la machine installée. Les paquets hérités de Fedora et les recettes peuvent évoluer.

| Catégorie | Applications et composants |
| --- | --- |
| Bureau | Hyprland, Waybar, SDDM |
| Terminal | Kitty |
| Fichiers et archives | Thunar, Xarchiver, p7zip |
| Images | imv |
| Lanceurs | Rofi (Wayland), Wofi |
| Notifications | Dunst |
| Session | Hyprlock, Hypridle, Hyprpaper |
| Audio | PipeWire, WirePlumber, Pavucontrol |
| Bluetooth | Blueman, BlueZ |
| Réseau | NetworkManager, OpenVPN, OpenConnect |
| Capture | Grim, Slurp |
| Écran | Wlsunset, Kanshi, Brightnessctl |
| Disques | GNOME Disks |
| Conteneurs | Distrobox |
| Éditeur | Vim |
| Énergie | TuneD, tuned-ppd |

Sources : [recette Hyprland](https://github.com/wayblueorg/wayblue/blob/live/recipes/recipe-hyprland.yml), [modules communs](https://github.com/wayblueorg/wayblue/blob/live/recipes/common/common-modules.yml), [modules Hyprland](https://github.com/wayblueorg/wayblue/blob/live/recipes/common/hyprland-modules.yml).

### Ajouts VantaOS

| Usage | Logiciels |
| --- | --- |
| Interface | [Vanta](https://github.com/codeurdeter/vanta) (Quickshell/QML), pont Chrome, raccourcis et contrôles système |
| Navigation | Google Chrome natif |
| Développement | VS Code natif, Git, Godot, Node.js, Python, JVM, C/C++, Go, Rust, .NET, Swift, SDK Android |
| Conteneurs | Podman rootless, podman-compose, Buildah, Skopeo |
| Jeux | Steam, Lutris, Gamescope, MangoHud, GameMode, Waydroid |
| Création | Blender, Kdenlive, OBS, GIMP, Krita, Audacity, Inkscape |
| Utilitaires | rclone, Tailscale, Foot, PCManFM, tmux, wf-recorder |

Godot, Steam, Lutris et les applications de création sont installés en Flatpak utilisateur. Les listes de référence sont [packages/native.txt](packages/native.txt), [packages/development.txt](packages/development.txt) et [packages/flatpaks.txt](packages/flatpaks.txt).

Le script ne réinstalle pas les RPM déjà présents. Il n'ajoute ni Firefox, ni LibreOffice, ni Thunderbird, ni Chromium. Il ne supprime pas de force les applications héritées de Wayblue : les retirer par override pourrait compliquer les mises à jour. Foot et PCManFM sont encore utilisés par la configuration actuelle ; une simplification possible serait de réutiliser Kitty et Thunar, déjà fournis par Wayblue. Ce remplacement n'est pas encore implémenté.

## Station de développement multiplateforme

| Cible | Outils et stratégie |
| --- | --- |
| Linux | GCC, Clang/LLVM, CMake, Ninja, Meson, Make, GDB/LLDB, Python, Go, Rust, .NET, Swift |
| Android | OpenJDK 17/21, Kotlin/Gradle via le wrapper des projets, SDK, NDK, CMake, ADB, Android Studio |
| Android / Google TV / Wear OS | Émulateur officiel Google, accélération KVM, images stables x86_64 sélectionnées selon le catalogue SDK |
| Windows | MinGW-w64 32/64 bits, CMake cross-compilation, .NET, Go ; runner Windows pour MSVC/WPF/SDK spécifiques |
| iOS / iPadOS / macOS / watchOS / tvOS | Édition de code sous Linux ; compilation Xcode sur un Mac. OSX-KVM est réservé à un hôte Apple compatible et reste expérimental ; pas pris en charge sur le Dell |
| Multiplateforme | Godot, Flutter/Dart, Node.js/TypeScript via projets, Podman, Git et GitHub CLI |

Les compilateurs et utilitaires RPM figurent dans `packages/development.txt`. Installer cette couche séparément si l'installation desktop est déjà terminée :

```bash
./dev/install-native.sh
# Redémarrer si une nouvelle génération RPM est préparée.
```

Android et Flutter téléchargent des composants volumineux à la demande ; aucun émulateur ne tourne en arrière-plan au démarrage.

```bash
./dev/android/setup.sh
./dev/flutter/install.sh
source ~/.config/vanta-dev.sh
./dev/doctor.sh
```

Android Studio : télécharger l'archive Linux officielle depuis https://developer.android.com/studio/ après lecture des conditions Google, puis utiliser le SHA-256 affiché :

```bash
./dev/android/install-studio.sh ~/downloads/android-studio-linux.tar.gz SHA256_OFFICIEL
vanta-android-studio
```

Les chemins réels de l'archive et du hash sont à adapter. SDK et AVD sont stockés sous `~/.local/share/android`, pas dans de nouveaux dossiers visibles du HOME. Le script SDK choisit des images stables et tente de créer VantaPhone, VantaTablet, VantaTV et VantaWatch, si les profils matériels correspondants existent. Il privilégie Google TV ; si l'image n'est pas disponible, il utilise Android TV et le signale dans la liste des paquets. Une image Automotive est téléchargée si disponible ; la création de son AVD se fait dans Device Manager. Les licences restent à accepter interactivement. Les SDK/API/NDK exacts doivent être choisis selon les besoins du projet.

**Apple :** Xcode, les SDK Apple et les simulateurs iPhone/iPad/Apple Watch/Apple TV ne sont pas fournis nativement sous Linux. Le projet [OSX-KVM](https://github.com/kholia/OSX-KVM) est l'option locale expérimentale : `./dev/apple/prepare-vm.sh`, puis suivre [le guide Apple local](dev/apple/README.md) et lancer `./dev/apple/start-vm.sh` après préparation de l'invité. `dev/apple/build.sh` s'exécute dans macOS avec Xcode. Aucun runner macOS n'est prévu. Le modèle `dev/ci/windows.yml` reste disponible. La licence Apple limite macOS virtualisé à du matériel Apple compatible ; le Dell ne remplit pas ces conditions standard. La signature et publication App Store ou Windows restent à configurer par projet.

Voir [dev/README.md](dev/README.md) pour les commandes, les limites et l'accélération des émulateurs.

## Gestion de l'énergie

Wayblue fournit TuneD avec tuned-ppd, compatible avec l'API des profils d'énergie utilisée par les bureaux Linux. Fedora a adopté cette approche à partir de Fedora 41.

| Critère | TuneD | TLP |
| --- | --- | --- |
| Intégration dans Wayblue | Native | Remplacement à configurer |
| Profils | Économie, équilibré, performance ; personnalisables | Profils configurables |
| Réglages CPU, PCIe, périphériques | Oui, selon le profil | Contrôle détaillé orienté portables |
| Seuils de recharge | Dépend du matériel et des réglages disponibles | Prise en charge sur matériels compatibles |
| Maintenance | Suit Fedora/Wayblue | Configuration spécifique à maintenir |
| Autonomie réelle sur Latitude 5400 | À mesurer | À mesurer |

**Choix VantaOS : conserver TuneD.** VantaBar utilise le gestionnaire présent via `powerprofilesctl` ou, en secours, `tlpctl` si TLP est déjà installé. Il ne lance pas un second gestionnaire concurrent.

| Bouton VantaBar | Profil demandé | Usage |
| --- | --- | --- |
| Silencieux | `power-saver` | Batterie, réduction de la consommation et de la chauffe |
| Normal | `balanced` | Navigation et travail courant |
| Performance | `performance` | Compilation, jeux, montage |

Ces boutons sélectionnent les profils existants ; les réglages TuneD spécifiques au Dell ne sont pas encore implémentés. Le profil performance dépend du matériel. Il n'est pas démontré que TuneD consomme moins que TLP sur ce portable. Évaluer à charge, luminosité et conditions comparables avant d'affiner les profils. Fedora 44 signale un conflit de paquets entre TLP et le système TuneD/tuned-ppd ; ne pas les superposer.

```bash
powerprofilesctl list
powerprofilesctl get
tuned-adm active
```

Documentation : [Fedora — TuneD](https://fedoraproject.org/wiki/Changes/TunedAsTheDefaultPowerProfileManagementDaemon), [Fedora 44 — conflits de gestionnaires](https://fedoramagazine.org/whats-new-fedora-workstation-44/), [TLP — documentation](https://linrunner.de/tlp/).

## Clavier

AZERTY français par défaut dans Hyprland et la configuration système XKB (`fr`). Verr. Maj. devient un deuxième Ctrl gauche (`ctrl:nocaps`) dans la session graphique ; le Ctrl d'origine reste inchangé. La console TTY utilise la disposition française standard. Les anciennes configurations système de clavier sont sauvegardées avant modification.

## Dossiers personnels et Google Drive

```text
~/
├── downloads/
├── media/
├── projects/
└── drive/
```

Les photos, vidéos, musiques, captures d’écran et enregistrements sont enregistrés directement dans `media/`, sans sous-dossiers créés par VantaOS. Les répertoires XDG visibles classiques ne sont pas recréés automatiquement. Les fichiers existants ne sont jamais supprimés. `projects` reste entièrement local, sans synchronisation.

Configurer Google Drive :

```bash
rclone config
# Créer un remote nommé google, de type Google Drive.
systemctl --user start rclone-drive.service
findmnt --mountpoint "$HOME/drive"
```

Ne pas écrire dans drive si le montage n'est pas actif. Les identifiants rclone restent locaux.

## Utilisation

### Onglets en mosaïque (expérimental)

VantaBar liste les onglets de toutes les fenêtres Chrome normales. Un clic sélectionne la page et sa fenêtre ; la barre d'adresse et les commandes arrière/avant/recharger ciblent la dernière fenêtre Chrome active. Le bouton `+` ouvre un onglet classique, `⊞` un nouveau panneau, `▥` (ou clic droit sur un onglet) détache un onglet existant sans rouvrir son URL, et `⊟` regroupe les fenêtres Chrome dans la dernière fenêtre active. Les panneaux sont des fenêtres natives, assemblées par le layout Dwindle de Hyprland, sans iframe ni nouveau moteur web. Les fenêtres d'autres applications peuvent partager la mosaïque. Le mode plein écran client `0 2` de Hyprland vise à masquer l'interface Chrome sans prendre la surface réservée par VantaBar. `Super+T` crée un panneau ; `Super+Maj+T` regroupe les onglets ; `Super+flèches` déplace le focus et `Super+Maj+flèches` déplace les fenêtres. `Super+F` maximise dans la zone de travail. Le comportement réel de Chrome/Wayland, les limites de redimensionnement et la fluidité restent à tester sur Wayblue. Le regroupement concerne toutes les fenêtres Chrome normales, y compris celles d'autres workspaces.


VantaBar gère les onglets Chrome, les raccourcis d'applications, la luminosité, la température de couleur, l'audio, les profils d'énergie et les captures.

| Raccourci | Action |
| --- | --- |
| Super + B | Déployer/réduire VantaBar |
| Super + L | Adresse/recherche |
| Super + N | Éclairage nocturne |
| Super + Entrée | Terminal |
| Super + F | Maximiser dans la zone de travail |
| Impr. écran | Capture de zone |

Waydroid nécessite une initialisation séparée via `vanta-waydroid` et un noyau compatible. Tailscale est activé mais nécessite une connexion. SSH, hibernation, pare-feu et gestionnaire de connexion restent sous le contrôle du système amont.

## Mises à jour et restauration

Wayblue fournit les mises à jour du système, du noyau et de la pile graphique. Le timer utilisateur Vanta actualise les Flatpaks. Les couches RPM locales peuvent nécessiter une adaptation en cas de changement de version Fedora.

Pour mettre à jour VantaOS :

```bash
cd vantaos
git pull
./install.sh
```

| Emplacement | Rôle |
| --- | --- |
| `~/.local/state/vantaos/original` | Sauvegarde des configurations utilisateur remplacées |
| `/var/lib/vantaos/original` | Sauvegarde des fichiers système remplacés |
| `/usr/local/bin`, `/usr/local/share` | Scripts et ressources persistants |
| `/etc/vanta` | Configuration commune |
| `/var/lib/vantaos/chrome.key` | Clé privée Chrome locale, réservée à root |

En cas de problème de session, passer sur une TTY, restaurer le fichier Hyprland d'origine depuis la sauvegarde ou déplacer le fichier Lua Vanta pour revenir à la configuration précédente, si disponible. Restaurer les fichiers user-dirs si nécessaire et démasquer `xdg-user-dirs-update.service`. Arrêter les services Vanta avec :

```bash
systemctl --user disable --now rclone-drive.service vanta-flatpak-update.timer
```

Un rollback rpm-ostree ne restaure pas automatiquement les fichiers persistants. Conserver la clé Chrome locale pour préserver l'identité de l'extension ; ne jamais la publier.

## Structure et validation

```text
install.sh       Installation locale
vanta.lock       Révision de Vanta utilisée
packages/        Listes RPM et Flatpak
files/system/    Configuration personnelle et utilitaires
dev/             SDK, émulateurs, compilation multiplateforme
tools/           Installation système/utilisateur
tests/           Tests de configuration
.github/         Vérifications du code source
```

Les tests de syntaxe et de sélection SDK ne valident pas l'installation sur un système Fedora réel. Les dépendances RPM, la configuration Hyprland, les AVD, l'intégration matérielle et la VM macOS locale et les builds Mac/Windows restent à tester. Les anciens profils matériels ne sont pas appliqués automatiquement.

Archives historiques : [ventaos](https://github.com/codeurdeter/ventaos), [archive/image-build](https://github.com/codeurdeter/ventaos/tree/archive/image-build).
