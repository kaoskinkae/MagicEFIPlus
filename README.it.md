![MagicEFI Plus](Screenshots/Header.png)

[🇬🇧 English](README.md) · [🇪🇸 Español](README.es.md) · [🇫🇷 Français](README.fr.md) · [🇩🇪 Deutsch](README.de.md) · **🇮🇹 Italiano** · [🇵🇹 Português](README.pt.md) · [🇷🇺 Русский](README.ru.md) · [🇨🇳 简体中文](README.zh-Hans.md)

# MagicEFI Plus 0.8.22

Gestisci le partizioni EFI interne e USB dalla barra dei menu di macOS.

[![Scarica l’app universale](Screenshots/Download-it.svg)](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.22/MagicEFIPlus-0.8.22-build38-Universal.zip)

[Xcode](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.22/MagicEFIPlus-0.8.22-Source.zip) · [Cronologia](CHANGELOG.md) · [Segnala un problema](https://github.com/kaoskinkae/MagicEFIPlus/issues/new) · [InsanelyMac](https://www.insanelymac.com/forum/topic/363532-magicefi-plus-086-%E2%80%93-efi-partitions-in-the-macos-menu-bar/)

**[Confronto tra strumenti per montare EFI →](COMPARISON.it.md)**

<a href="https://developer.apple.com/xcode/swiftui/"><img src="https://developer.apple.com/assets/elements/icons/swiftui/swiftui-96x96_2x.png" width="24" height="24" align="middle" alt="SwiftUI"> <strong>Sviluppato con SwiftUI</strong></a> · macOS 13.5+ · Intel / Apple Silicon

![OpenCore · iMac19,1 · iMac17,1](Screenshots/SMBIOS.png)

## Primi passi

Chiudi la versione precedente, estrai lo ZIP e sposta l’app in Applicazioni. Aprila e fai clic sulla manta. Nelle impostazioni puoi scegliere fra otto lingue, attivare Glass e mostrare i dettagli. Se il menu resta chiuso per dieci secondi, si riapre sull’elenco dei dischi.

Gestisci le partizioni EFI dalla barra dei menu di macOS 13.5 o successivo. L’app universale include Intel e Apple Silicon ed è pensata soprattutto per Hackintosh e Mac Intel. Il rilevamento delle EFI esterne su Apple Silicon richiede ulteriori test. Firma ad hoc, senza autenticazione notarile Apple.

## Aggiornamenti

All’avvio e ogni 15 minuti l’app verifica gli aggiornamenti e mostra le novità. Scegli «Aggiorna ora» per verificare e installare la nuova versione al termine delle operazioni EFI e riaprire l’app, oppure «Più tardi» per rimandare.

<details>
<summary>Riconoscere ogni EFI</summary>

Monta la EFI per vedere il modello configurato in EFI/OC/config.plist. Il SanDisk e la chiavetta USB usano entrambi OpenCore 1.0.8 con modelli diversi, iMac19,1 e iMac17,1. Il file rimane intatto e i numeri di serie restano nascosti. Se il modello manca, compare solo il bootloader. Rimonta la EFI per aggiornare il valore memorizzato.

Con il tasto destro puoi montare in sola lettura, gestire i preferiti, scegliere le icone e salvare un archivio ZIP fuori dalla EFI. Conservalo in privato perché può contenere identificativi. Il comando rosso ⏏ smonta solo la EFI. Espelli il dispositivo prima di scollegarlo.

Il simbolo USB indica il collegamento. Il rilevamento automatico riconosce macOS, Windows (incluso UFSD_NTFS) e Linux. La bandiera blu indica il percorso di avvio identificato. Un punto arancione segnala aggiornamenti delle versioni riconosciute di OpenCore o Clover. L’app non installa i bootloader.

| Dischi | Impostazioni e crediti |
| --- | --- |
| ![Dischi](Screenshots/Drives.png) | ![Impostazioni e crediti](Screenshots/Settings.png) |

[Galleria delle icone](Icons/README.md)

</details>

<details>
<summary>Compilazione e test</summary>

Estrai il progetto e apri MagicEFIPlus.xcodeproj con Xcode 26 oppure esegui questi comandi nella cartella del progetto.

```sh
bash build.sh
bash Tests/ReleaseChecks.sh
build/Build/Products/Release/MagicEFIPlus.app/Contents/MacOS/MagicEFIPlus --test-windows
```

</details>

## Collaboratori · 3

| | Collaboratori | MagicEFI Plus |
|:---:|:---|:---|
| <a href="https://github.com/kaoskinkae"><img src="https://github.com/kaoskinkae.png?size=96" width="44" height="44" alt=""></a> | **[kaoskinkae](https://github.com/kaoskinkae)** | Ideazione, design e prove su hardware reale |
| <a href="https://github.com/kgp-macPro"><img src="https://github.com/kgp-macPro.png?size=96" width="44" height="44" alt=""></a> | **[KGP](https://github.com/kgp-macPro)** | Icone dei dischi |
| <a href="https://openai.com/codex/"><img src="https://github.com/openai.png?size=96" width="44" height="44" alt="OpenAI"></a> | **[OpenAI Codex](https://openai.com/codex/)** | Assistenza SwiftUI, debug e test automatici |

## Idea originale

[**plvxt**](https://plvxt.github.io/magicefi/) ha creato MagicEFI e ispirato questa implementazione indipendente.

Codice · [MIT](LICENSE)

Icone di KGP per uso non commerciale · [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/) · [Credits.txt](Credits.txt)
