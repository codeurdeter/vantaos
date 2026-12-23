# Développement Apple dans une VM locale

VantaOS prépare QEMU/KVM et propose une intégration **optionnelle** avec [OSX-KVM](https://github.com/kholia/OSX-KVM). Aucun runner macOS distant. Le projet est expérimental et non pris en charge par Apple sur PC. La [licence macOS](https://www.apple.com/legal/sla/) limite la virtualisation à du matériel Apple répondant à ses conditions : sur un Dell, cette installation n'entre pas dans les conditions standard. Vérifier les droits applicables avant de procéder.

Depuis le dépôt :

```bash
./dev/install-native.sh
# Redémarrer si une génération RPM a été préparée.
./dev/apple/prepare-vm.sh
```

Le script prépare le dépôt amont sous `~/.local/share/vantaos/vm/OSX-KVM`, affiche sa révision et ne télécharge pas macOS, ne modifie pas les paramètres KVM et ne démarre pas la VM. Suivre le README officiel du projet pour préparer l'installateur, le disque virtuel et OpenCore. Une fois la VM préparée :

```bash
./dev/apple/start-vm.sh
```

Dans un invité macOS compatible, installer Xcode et les composants Simulator depuis Xcode Settings > Components. Le script `dev/apple/build.sh` s'exécute dans l'invité. Les simulateurs iOS, iPadOS, watchOS et tvOS ne sont pas des invités KVM autonomes ; ils s'exécutent avec Xcode sous macOS. Les versions Xcode/macOS/SDK doivent être compatibles entre elles et avec l'architecture x86_64.

L'accélération KVM du CPU ne signifie pas accélération graphique Metal. OSX-KVM ne garantit pas l'accélération graphique de l'invité ; les simulateurs et Xcode peuvent être lents ou incompatibles. Réserver assez de RAM et de disque SSD, ne pas lancer simultanément tous les AVD Android et la VM. Pas de passthrough GPU, réglage noyau, permissions input ou désactivation SELinux automatiques. Aucun binaire Apple, image disque, clé ou certificat n'est redistribué.

Le lancement et les simulateurs ne sont pas validés sur le Dell.
