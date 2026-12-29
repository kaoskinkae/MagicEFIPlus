![MagicEFI Plus](Screenshots/Header.png)

[🇬🇧 English](README.md) · [🇪🇸 Español](README.es.md) · [🇫🇷 Français](README.fr.md) · **🇩🇪 Deutsch** · [🇮🇹 Italiano](README.it.md) · [🇵🇹 Português](README.pt.md) · [🇷🇺 Русский](README.ru.md) · [🇨🇳 简体中文](README.zh-Hans.md)

# MagicEFI Plus 0.8.19

Verwalte interne und externe USB-EFI-Partitionen über die macOS-Menüleiste.

[![Universelle App laden](Screenshots/Download-de.svg)](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.19/MagicEFIPlus-0.8.19-build35-Universal.zip)

[Xcode](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.19/MagicEFIPlus-0.8.19-Source.zip) · [Änderungen](CHANGELOG.md) · [Fehler melden](https://github.com/kaoskinkae/MagicEFIPlus/issues/new) · [InsanelyMac](https://www.insanelymac.com/forum/topic/363532-magicefi-plus-086-%E2%80%93-efi-partitions-in-the-macos-menu-bar/)

**[EFI-Werkzeuge im Vergleich →](COMPARISON.de.md)**

<a href="https://developer.apple.com/xcode/swiftui/"><img src="https://developer.apple.com/assets/elements/icons/swiftui/swiftui-96x96_2x.png" width="24" height="24" align="middle" alt="SwiftUI"> <strong>Mit SwiftUI entwickelt</strong></a> · macOS 13.5+ · Intel / Apple Silicon

![OpenCore · iMac19,1 · iMac17,1](Screenshots/SMBIOS.png)

## Erste Schritte

Beende die alte Version, entpacke das ZIP und ziehe die App in den Ordner Programme. Öffne sie und klicke auf den Mantarochen. In den Einstellungen findest du acht Sprachen, den Glass-Effekt und Laufwerksdetails. Bleibt das Menü zehn Sekunden geschlossen, öffnet es sich wieder mit der Laufwerksliste.

Verwalte EFI-Partitionen direkt über die Menüleiste ab macOS 13.5. Die Universal-App enthält Intel- und Apple-Silicon-Code. Sie ist vor allem für Hackintosh und Intel-Macs gedacht. Die Erkennung externer EFI-Partitionen auf Apple Silicon muss noch getestet werden. Die App ist ad hoc signiert und nicht notarisiert.

## Updates

Beim Start und alle 24 Stunden zeigt die App verfügbare Updates mit Versionshinweisen an. „Jetzt aktualisieren“ prüft das Update und startet die App nach Abschluss laufender EFI-Vorgänge neu. Mit „Später“ verschiebst du die Installation.

<details>
<summary>EFI-Partitionen unterscheiden</summary>

Binde die EFI-Partition ein, um das Modell aus EFI/OC/config.plist zu sehen. SanDisk und USB-Stick verwenden beide OpenCore 1.0.8, aber unterschiedliche Modelle (iMac19,1 und iMac17,1). Die Datei bleibt unverändert. Seriennummern werden nicht angezeigt. Fehlt das Modell, bleibt der Bootloader sichtbar. Erneutes Einbinden aktualisiert den gespeicherten Wert.

Per Rechtsklick kannst du die EFI schreibgeschützt einbinden, Favoriten verwalten, Symbole auswählen und eine ZIP-Sicherung außerhalb der EFI erstellen. Halte die Sicherung privat, da sie Gerätekennungen enthalten kann. Der rote Befehl ⏏ trennt nur die EFI-Partition. Wirf das Gerät vor dem Abziehen separat aus.

Die USB-Markierung zeigt die Verbindung an. Die Automatik erkennt macOS, Windows einschließlich UFSD_NTFS und Linux. Die blaue Flagge zeigt den erkannten Startpfad. Ein orangefarbener Punkt meldet Updates für erkannte OpenCore- oder Clover-Versionen. Die App installiert keine Bootloader.

| Laufwerke | Einstellungen und Mitwirkende |
| --- | --- |
| ![Laufwerke](Screenshots/Drives.png) | ![Einstellungen und Mitwirkende](Screenshots/Settings.png) |

[Symbolgalerie](Icons/README.md)

</details>

<details>
<summary>Erstellen und testen</summary>

Entpacke das Projekt und öffne MagicEFIPlus.xcodeproj in Xcode 26 oder führe diese Befehle im Projektordner aus.

```sh
bash build.sh
bash Tests/ReleaseChecks.sh
build/Build/Products/Release/MagicEFIPlus.app/Contents/MacOS/MagicEFIPlus --test-windows
```

</details>

## Mitwirkende · 3

| | Mitwirkende | MagicEFI Plus |
|:---:|:---|:---|
| <a href="https://github.com/kaoskinkae"><img src="https://github.com/kaoskinkae.png?size=96" width="44" height="44" alt=""></a> | **[kaoskinkae](https://github.com/kaoskinkae)** | Konzept, Gestaltung und Hardwaretests |
| <a href="https://github.com/kgp-macPro"><img src="https://github.com/kgp-macPro.png?size=96" width="44" height="44" alt=""></a> | **[KGP](https://github.com/kgp-macPro)** | Laufwerkssymbole |
| <a href="https://openai.com/codex/"><img src="https://github.com/openai.png?size=96" width="44" height="44" alt="OpenAI"></a> | **[OpenAI Codex](https://openai.com/codex/)** | Unterstützung bei SwiftUI, Fehlersuche und automatisierten Tests |

## Ursprüngliche Idee

[**plvxt**](https://plvxt.github.io/magicefi/) entwickelte MagicEFI und inspirierte diese eigenständige Umsetzung.

Quellcode · [MIT](LICENSE)

KGP-Symbole für nicht kommerzielle Nutzung · [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/) · [Credits.txt](Credits.txt)
