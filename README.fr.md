![MagicEFI Plus](Screenshots/Header.png)

[🇬🇧 English](README.md) · [🇪🇸 Español](README.es.md) · **🇫🇷 Français** · [🇩🇪 Deutsch](README.de.md) · [🇮🇹 Italiano](README.it.md) · [🇵🇹 Português](README.pt.md) · [🇷🇺 Русский](README.ru.md) · [🇨🇳 简体中文](README.zh-Hans.md)

# MagicEFI Plus 0.8.20

Gérez les partitions EFI internes et USB depuis la barre des menus de macOS.

[![Télécharger l’application universelle](Screenshots/Download-fr.svg)](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.20/MagicEFIPlus-0.8.20-build36-Universal.zip)

[Xcode](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.20/MagicEFIPlus-0.8.20-Source.zip) · [Historique](CHANGELOG.md) · [Signaler un problème](https://github.com/kaoskinkae/MagicEFIPlus/issues/new) · [InsanelyMac](https://www.insanelymac.com/forum/topic/363532-magicefi-plus-086-%E2%80%93-efi-partitions-in-the-macos-menu-bar/)

**[Comparer les outils de montage EFI →](COMPARISON.fr.md)**

<a href="https://developer.apple.com/xcode/swiftui/"><img src="https://developer.apple.com/assets/elements/icons/swiftui/swiftui-96x96_2x.png" width="24" height="24" align="middle" alt="SwiftUI"> <strong>Développé avec SwiftUI</strong></a> · macOS 13.5+ · Intel / Apple Silicon

![OpenCore · iMac19,1 · iMac17,1](Screenshots/SMBIOS.png)

## Premiers pas

Quittez la version précédente, décompressez le ZIP et déplacez l’application dans Applications. Ouvrez-la et cliquez sur la raie manta. Les réglages proposent huit langues, l’effet Glass et les détails des disques. Après dix secondes de fermeture, le menu revient aux disques.

Gérez vos partitions EFI dans la barre des menus de macOS 13.5 ou version ultérieure. L’application universelle fonctionne sur Intel et Apple Silicon. Elle vise surtout les Hackintosh et les Mac Intel. La détection des EFI externes sur Apple Silicon reste à tester. Signature ad hoc, sans notarisation.

## Mises à jour

Au démarrage puis toutes les 15 minutes, l’application recherche les mises à jour et affiche les nouveautés. Choisissez « Mettre à jour » pour vérifier puis installer la mise à jour après les opérations EFI et relancer l’application, ou « Plus tard » pour reporter.

<details>
<summary>Identifier chaque EFI</summary>

Montez une EFI pour voir le modèle défini dans EFI/OC/config.plist. Le SanDisk et la clé USB utilisent OpenCore 1.0.8, mais leurs modèles sont iMac19,1 et iMac17,1. Le fichier reste intact et les numéros de série restent masqués. Sans modèle valide, seul le chargeur apparaît. Remontez la partition pour actualiser la valeur en cache.

Un clic droit permet de monter en lecture seule, de gérer les favoris, de choisir les icônes et de sauvegarder le dossier EFI au format ZIP ailleurs que sur la partition. Gardez cette archive privée, car elle peut contenir des identifiants. La commande rouge ⏏ démonte uniquement la partition EFI. Éjectez le périphérique avant de le débrancher.

Le badge USB indique la connexion. Le mode automatique reconnaît macOS, Windows (dont UFSD_NTFS) et Linux. Le drapeau bleu signale le chemin de démarrage détecté. Un point orange indique une mise à jour disponible pour une version reconnue d’OpenCore ou de Clover. L’application ne les installe jamais.

| Disques | Réglages et crédits |
| --- | --- |
| ![Disques](Screenshots/Drives.png) | ![Réglages et crédits](Screenshots/Settings.png) |

[Galerie des icônes](Icons/README.md)

</details>

<details>
<summary>Compilation et tests</summary>

Décompressez le projet et ouvrez MagicEFIPlus.xcodeproj dans Xcode 26 ou exécutez ces commandes dans le dossier du projet.

```sh
bash build.sh
bash Tests/ReleaseChecks.sh
build/Build/Products/Release/MagicEFIPlus.app/Contents/MacOS/MagicEFIPlus --test-windows
```

</details>

## Contributeurs · 3

| | Contributeurs | MagicEFI Plus |
|:---:|:---|:---|
| <a href="https://github.com/kaoskinkae"><img src="https://github.com/kaoskinkae.png?size=96" width="44" height="44" alt=""></a> | **[kaoskinkae](https://github.com/kaoskinkae)** | Création, conception et essais sur matériel réel |
| <a href="https://github.com/kgp-macPro"><img src="https://github.com/kgp-macPro.png?size=96" width="44" height="44" alt=""></a> | **[KGP](https://github.com/kgp-macPro)** | Icônes de disques |
| <a href="https://openai.com/codex/"><img src="https://github.com/openai.png?size=96" width="44" height="44" alt="OpenAI"></a> | **[OpenAI Codex](https://openai.com/codex/)** | Assistance SwiftUI, débogage et tests automatisés |

## Idée originale

[**plvxt**](https://plvxt.github.io/magicefi/) a créé MagicEFI et inspiré cette implémentation indépendante.

Code · [MIT](LICENSE)

Icônes de KGP réservées à un usage non commercial · [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/) · [Credits.txt](Credits.txt)
