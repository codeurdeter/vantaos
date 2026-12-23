# Développement multiplateforme

Le but est de pouvoir développer depuis VantaOS sans transformer le système en image maison. Les outils Fedora se mettent à jour avec Wayblue ; les SDK officiels restent sous `~/.local`. Les SDK sont téléchargés sur demande et ne sont pas redistribués.

## Android, Android TV, Google TV, Wear OS

1. Installer les paquets natifs avec `./dev/install-native.sh`, redémarrer si nécessaire.
2. Exécuter `./dev/android/setup.sh` pour télécharger les outils Google, accepter les licences et installer SDK/NDK/émulateur et images stables. La sélection est dynamique (catalogue Google stable) : les versions d'un projet peuvent être ajoutées avec sdkmanager.
3. Télécharger Android Studio sur https://developer.android.com/studio/ et installer avec `./dev/android/install-studio.sh ARCHIVE SHA256`. Dans le wizard, utiliser le SDK `~/.local/share/android/sdk`. Le script de lancement est `vanta-android-studio`.

```bash
source ~/.config/vanta-dev.sh
sdkmanager --list
adb devices
emulator -accel-check
emulator -list-avds
emulator -avd VantaPhone -gpu auto
emulator -avd VantaTV -gpu auto
emulator -avd VantaWatch -gpu auto
```

Les AVD n'existent que si le catalogue et les profils le permettent ; vérifier avec emulator -list-avds. Android TV n'est pas identique à une image Google TV. Pour Wear OS, choisir les images et tailles de montres disponibles dans Device Manager. Pour Android Automotive, créer le profil dans Device Manager. Les tests de compatibilité physique et les services Google Play exigent parfois de vrais appareils. Pour un téléphone réel, activer le débogage USB ou sans fil et autoriser uniquement l'ordinateur de confiance.

KVM : activer VT-x/AMD-V dans le BIOS/UEFI et vérifier `ls -l /dev/kvm`, `id`, `emulator -accel-check`. Si le périphérique appartient au groupe kvm et que l'utilisateur n'en fait pas partie, `sudo usermod -aG kvm "$USER"` puis fermer la session. Ne pas désactiver SELinux ou ouvrir /dev/kvm à tous. Ne lancer que les émulateurs nécessaires pour préserver la mémoire. Laisser le GPU en auto ; passer en logiciel si une incompatibilité est constatée. Les snapshots sont gérés par l'émulateur officiel.

Fedora 44 ne fournit plus les paquets natifs OpenJDK 17/21 ; VantaOS installe OpenJDK 25. Pour les projets Android/Gradle qui requièrent Java 17 ou 21, utiliser le JBR compatible d'Android Studio ou un JDK Eclipse Temurin installé séparément, puis définir `JAVA_HOME`. Le script Android accepte cette variable et utilise Java 25 uniquement comme solution de repli ; la compatibilité dépend de la version des outils Google et de Gradle.

Pour Kotlin/Java, utiliser `./gradlew` du projet (version Gradle fixée par le projet). Pour les versions Android exactes, voir compileSdk, buildToolsVersion et ndkVersion dans Gradle. Les SDK Google ne remplacent pas Waydroid, qui sert à exécuter des apps au quotidien.

## Flutter et outils web

```bash
./dev/flutter/install.sh
source ~/.config/vanta-dev.sh
flutter doctor
flutter build apk
flutter build web
```

Flutter/Dart provient du canal stable officiel. Pour TypeScript, React/React Native/Expo, utiliser le gestionnaire de paquets et les versions définis par le projet ; ne pas installer globalement toutes les CLI. Android natif et Android TV/Wear utilisent le SDK Google. Flutter iOS nécessite macOS/Xcode ; Flutter Windows nécessite Windows et Visual Studio. Les export templates Godot sont gérés depuis Godot, selon la version du moteur. Configurer les chemins Java/Android SDK dans ses paramètres d'export.

## Windows

C/C++ en x86-64 :

```bash
cmake -S . -B build-windows -DCMAKE_TOOLCHAIN_FILE=/chemin/vers/vantaos/dev/windows/mingw64.cmake
cmake --build build-windows
```

.NET multiplateforme : `dotnet publish -c Release -r win-x64 --self-contained true` selon le projet. WPF/WinForms, MSVC, Windows SDK, MSIX et tests natifs nécessitent un environnement Windows pour une validation fiable ; utiliser le modèle CI Windows ou une VM Windows licite. Go : `GOOS=windows GOARCH=amd64 CGO_ENABLED=0 go build` pour les projets sans CGo. Pour Rust, installer la cible x86_64-pc-windows-gnu avec rustup si le projet utilise rustup, et utiliser MinGW comme linker ; le compilateur Fedora Rust ne fournit pas automatiquement toutes les cibles.

## Apple : VM locale

Utiliser [OSX-KVM](https://github.com/kholia/OSX-KVM) avec QEMU/KVM, selon les conditions de licence Apple. Aucun runner macOS. Voir [apple/README.md](apple/README.md). Lancer `./dev/apple/prepare-vm.sh`, préparer l'invité en suivant la documentation amont, puis `./dev/apple/start-vm.sh`. Le script de compilation Xcode est destiné à l'intérieur de macOS. Swift sur Linux ne remplace pas les SDK Apple.

## Documentation officielle

- https://developer.android.com/studio
- https://developer.android.com/tools/sdkmanager
- https://developer.android.com/tools/avdmanager
- https://developer.android.com/studio/run/emulator-acceleration
- https://docs.flutter.dev/get-started/install
- https://developer.apple.com/xcode/system-requirements/
- https://docs.github.com/en/actions/concepts/runners/github-hosted-runners

Les scripts sont préparés pour Fedora Atomic x86_64 et n'ont pas encore été exécutés sur le Dell.
