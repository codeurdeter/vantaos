# VantaOS

Configuration personnelle de Wayblue Hyprland : un bureau minimaliste orienté navigateur, développement, création et jeux. Fedora et Wayblue assurent la maintenance du système ; VantaOS fournit les configurations et scripts locaux.

**Pas d'image système personnalisée, pas de serveur de compilation, pas de secrets GitHub.** L'application [Vanta](https://github.com/codeurdeter/vanta) est développée séparément ; `vanta.lock` fixe la révision utilisée par cette configuration.

## Objectif et reprise par un agent local

Le document [AGENTS.md](AGENTS.md) décrit la vision complète, les exigences personnelles, les limites actuelles et la méthode de validation sur le Dell Latitude 5400. C'est le point de départ pour tout agent qui reprend le développement ou la configuration sur la machine. Le README présente l'installation et les fonctions prévues ; leur état réel doit être vérifié sur le système en cours d'exécution.

## Installation

### Prérequis

- Un PC x86_64 avec **Fedora Sway Atomic 44** déjà installé.
- Une connexion Internet et un compte utilisateur avec les droits sudo.
- Le script ne partitionne pas le disque et n'installe pas Fedora à ta place.

[ISO Fedora Sway Atomic 44](https://download.fedoraproject.org/pub/fedora/linux/releases/44/Sericea/x86_64/iso/Fedora-Sericea-ostree-x86_64-44-1.7.iso) · [Miroir Fedora 44](https://fedora.c3sl.ufpr.br/linux/releases/44/Sericea/x86_64/iso/)

### Installation

Depuis un terminal de Sway Atomic :

```bash
git clone https://github.com/codeurdeter/vantaos.git
cd vantaos
./install.sh
```

C'est la seule commande à lancer. L'installateur installe un service systemd qui poursuit automatiquement le travail après chaque redémarrage :

1. Passage de Sway Atomic à Wayblue Hyprland.
2. Activation de l'image Wayblue signée.
3. Installation des dépendances RPM.
4. Installation système de VantaOS.
5. Installation de la configuration utilisateur et des applications Flatpak à l'ouverture de session.

**Tu n'as pas à relancer `./install.sh` après les redémarrages.** Le PC redémarre automatiquement lorsque rpm-ostree prépare une nouvelle génération. La dernière étape utilisateur se lance automatiquement à la prochaine ouverture de session.

Pour vérifier l'étape suivante sans rien modifier :

```bash
./install.sh --check
```

Pour suivre l'installation :

```bash
journalctl -fu vantaos-installer-resume.service
```

L'installation est prévue pour Fedora 44 uniquement, conformément à `wayblue.lock` et à la recette Wayblue Hyprland. Elle refuse les autres versions majeures au lieu de tenter un rebase risqué. Les configurations utilisateur et système remplacées sont sauvegardées avant modification.

## Using the desktop

One page or application fills the screen; the bar on the left switches between them. Side by side only happens on request, and the new view always comes on the right. A short press on `Super` opens the "Go to…" field; holding it shows the number of each tab. `Super+F1` lists the shortcuts, read from the running configuration.

| Action | How |
| --- | --- |
| Go anywhere | `Super`, `Super+Space` or a click on "Go to…": applications, open pages, addresses, history, Google proposals, files, sums, commands. The best match completes itself: "what" + Enter opens WhatsApp Web if you use it |
| New tab, new terminal | Large buttons at the top; `Super+Return` for the terminal |
| Next or previous tab, tab number | `Super+Down`, `Super+Up`, `Super+1` to `Super+9`. A number without a tab is a new place: what you open next goes there |
| Move a tab | Drag it, `Super+Shift+Up/Down`, or `Super+Shift+1` to `9` |
| Pin a tab | Right-click: it loses its cross and `Super+Q` no longer closes it |
| Show side by side | Drag a tab onto another and hold half a second, or `Super+S`; `Super+T` opens a new page on the right |
| Change side, swap, resize | `Super+Left/Right`, with `Shift`, with `Ctrl`; or drag the border (snaps to 1/4, 1/3, 1/2, 2/3, 3/4) |
| One above the other | `Super+R` turns the pages shown together, or "Below" in the choices of a tab |
| Float a page above the others | "Float" in its choices, `Super+Shift+O`, or drag it out of the bar. Its head moves it, puts it away, makes it a page again or closes it. `Super+O` shows or hides it |
| Go back to the pages seen before | `Alt+Tab` or `Super+Tab`: hold the key, each `Tab` goes one further; with `Shift` the other way |
| Move or resize a floating page | Drag its contour or a corner; or `Super` + drag, `Super` + right-drag anywhere on it |
| Keep a page in sight in the bar | `Super+W`, or "In the bar" in the options of its tab (right click): it goes to the bottom of the bar under its title, two at most. Dropping its row there does the same, dragging it back into the list ends it. The edge above each page sets its height, a double click gives its real shape back. From a quarter of the screen the tabs are in two columns, and the two titles share a line |
| Close, undo | Cross or `Super+Q`; `Super+Z` |
| Address | `Super+L` |
| Clipboard history | `Super+V`: choosing an entry pastes it. Kept in memory only, never what a password manager copies |
| Notifications | At the bottom of the bar until you remove them; all of them behind the bell (`Super+A`) |
| Player and sound | The speaker of a tab unfolds its controls under it: previous, pause, next, the moment of the video and its own volume. Light and sound of the computer are at the top, behind one button when the bar is small |
| Copy text from the screen | `Super+Print`, then draw around it |
| Ask Claude | End the question with `?` in "Go to…" (needs Claude Code) |
| Brightness, sound | Drag or scroll the lines (5 % steps); drag, scroll or click the number for an exact value |
| Settings | The wheel at the top right, or `Super+I`: captures, sound output, microphone, keyboard light, night light, zoom, power |
| Date | Click it: ready-made formats, or your own |
| Screen zoom | Settings (50 to 250 %), or `Super` with the `)`, `=` and `à` keys |
| Lock | `Super+Escape`; by itself after five minutes without activity and before sleep |
| Full screen without the bar | `F11` |

What you type in "Go to…" is sent to Google for its proposals, as Chrome's own address bar does. The Chrome history is only read on this computer. A question to Claude is sent to Anthropic, only when you choose it. The extension may run in web pages for one thing: to read and change the volume of the page whose player is in the bar.

If the lock screen ever refuses to open, switch to a text console (`Ctrl+Alt+F3`), log in and run `pkill -USR1 hyprlock`.

## Hibernation

```bash
pkexec "$PWD/tools/hibernation.sh"          # once, then restart
pkexec "$PWD/tools/hibernation.sh" remove   # take it away
```

Creates a swap file a little larger than the memory on the encrypted disk (btrfs only, refused on an unencrypted disk) and adds the resume part to the start of the system. Prepared on the Dell Latitude 5400; waking up from hibernation has not been tested yet.

## Live changes

```bash
vanta-dev on        # the desktop runs from ~/vantaos and ~/projects/vanta: saving a file is enough
vanta-dev off       # back to the installed version
vanta-dev install   # install the sources on this machine (password); needed for the Chrome extension
```

## Control by Claude (MCP)

`vanta-mcp` is a local MCP server without dependencies: screenshots, windows, mouse, keyboard, zoom, bar. It gives Claude full control of the session.

```bash
claude mcp add --scope user vanta-desktop -- /usr/local/bin/vanta-mcp
```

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
| Interface | [Vanta](https://github.com/codeurdeter/vanta) (Rust), pont Chrome, raccourcis et contrôles système |
| Navigation | Google Chrome natif |
| Développement | VS Code dans un onglet de Chrome (`code`), Git, Godot, Node.js, Python, JVM, C/C++, Go, Rust, .NET, Swift, SDK Android |
| Conteneurs | Podman rootless, podman-compose, Buildah, Skopeo |
| Jeux | Steam, Lutris, Gamescope, MangoHud, GameMode, Waydroid |
| Création | Blender, Kdenlive, OBS, GIMP, Krita, Audacity, Inkscape |
| Bloc-notes | Mousepad, qui ouvre tous les textes par défaut, code et réglages compris |
| Images | imv, qui ouvre toutes les images par défaut (flèches : image suivante, molette : zoom, `f` : plein écran, `q` : fermer) |
| Utilitaires | rclone, Tailscale, Foot, PCManFM, tmux, wf-recorder |

Godot, Steam, Lutris et les applications de création sont installés en Flatpak utilisateur. Les listes de référence sont [packages/native.txt](packages/native.txt), [packages/development.txt](packages/development.txt) et [packages/flatpaks.txt](packages/flatpaks.txt).

Le script ne réinstalle pas les RPM déjà présents. Il n'ajoute ni Firefox, ni LibreOffice, ni Thunderbird, ni Chromium. Il ne supprime pas de force les applications héritées de Wayblue : les retirer par override pourrait compliquer les mises à jour. Foot et PCManFM sont encore utilisés par la configuration actuelle ; une simplification possible serait de réutiliser Kitty et Thunar, déjà fournis par Wayblue. Ce remplacement n'est pas encore implémenté.

## Station de développement multiplateforme

| Cible | Outils et stratégie |
| --- | --- |
| Linux | GCC, Clang/LLVM, CMake, Ninja, Meson, Make, GDB/LLDB, Python, Go, Rust, .NET, Swift |
| Android | OpenJDK 25 natif (JDK 17/21 séparés selon le projet), Kotlin/Gradle via le wrapper des projets, SDK, NDK, CMake, ADB, Android Studio |
| Android / Google TV / Wear OS | Émulateur officiel Google, accélération KVM, images stables x86_64 sélectionnées selon le catalogue SDK |
| iOS / iPadOS / macOS / watchOS / tvOS | Édition de code sous Linux ; compilation Xcode sur un Mac. OSX-KVM est réservé à un hôte Apple compatible et reste expérimental ; pas pris en charge sur le Dell |
| Multiplateforme | Godot, Flutter/Dart, Node.js/TypeScript via projets, Podman, Git et GitHub CLI |

Les compilateurs et utilitaires RPM figurent dans `packages/development.txt` et sont installés par `./install.sh`. Sur un système Wayblue déjà configuré, tu peux aussi ajouter uniquement cette couche :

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

**Apple :** Xcode, les SDK Apple et les simulateurs iPhone/iPad/Apple Watch/Apple TV ne sont pas fournis nativement sous Linux. Le projet [OSX-KVM](https://github.com/kholia/OSX-KVM) est l'option locale expérimentale : `./dev/apple/prepare-vm.sh`, puis suivre [le guide Apple local](dev/apple/README.md) et lancer `./dev/apple/start-vm.sh` après préparation de l'invité. `dev/apple/build.sh` s'exécute dans macOS avec Xcode. Aucun runner macOS n'est prévu. La licence Apple limite macOS virtualisé à du matériel Apple compatible ; le Dell ne remplit pas ces conditions standard. La signature et publication App Store ou Windows restent à configurer par projet.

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

Les gestes et raccourcis du bureau sont décrits dans [Using the desktop](#using-the-desktop).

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
```

Les tests de syntaxe et de sélection SDK ne valident pas l'installation sur un système Fedora réel. Les dépendances RPM, la configuration Hyprland, les AVD, l'intégration matérielle et la VM macOS locale restent à tester. Les anciens profils matériels ne sont pas appliqués automatiquement.

Archives historiques : [ventaos](https://github.com/codeurdeter/ventaos), [archive/image-build](https://github.com/codeurdeter/ventaos/tree/archive/image-build).
