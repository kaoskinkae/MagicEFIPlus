![MagicEFI Plus](Screenshots/Header.png)

[🇬🇧 English](README.md) · [🇪🇸 Español](README.es.md) · [🇫🇷 Français](README.fr.md) · **🇩🇪 Deutsch** · [🇮🇹 Italiano](README.it.md) · [🇵🇹 Português](README.pt.md) · [🇷🇺 Русский](README.ru.md) · [🇨🇳 简体中文](README.zh-Hans.md)

# MagicEFI Plus 0.8.15

<a href="https://developer.apple.com/xcode/swiftui/"><img src="https://developer.apple.com/assets/elements/icons/swiftui/swiftui-96x96_2x.png" width="32" height="32" align="middle" alt="SwiftUI"> <strong>Mit SwiftUI entwickelt</strong></a>

[**Universelle App laden**](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.15/MagicEFIPlus-0.8.15-Universal.zip) · [Xcode-Projekt](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.15/MagicEFIPlus-0.8.15-Source.zip) · [Versionshinweise](https://github.com/kaoskinkae/MagicEFIPlus/releases/tag/v0.8.15)

Verwalte EFI-Partitionen direkt über die Menüleiste ab macOS 13.5. Die Universal-App enthält Intel- und Apple-Silicon-Code. Sie ist vor allem für Hackintosh und Intel-Macs gedacht. Die Erkennung externer EFI-Partitionen auf Apple Silicon muss noch getestet werden. Die App ist ad hoc signiert und nicht notarisiert.

Beende die alte Version, entpacke das ZIP und ziehe die App in den Ordner Programme. Öffne sie und klicke auf den Mantarochen. In den Einstellungen findest du acht Sprachen, den Glass-Effekt und Laufwerksdetails. Bleibt das Menü zehn Sekunden geschlossen, öffnet es sich wieder mit der Laufwerksliste.

## 0.8.14 · EFI-Partitionen unterscheiden

Binde die EFI-Partition ein, um das Modell aus EFI/OC/config.plist zu sehen. SanDisk und USB-Stick verwenden beide OpenCore 1.0.8, aber unterschiedliche Modelle (iMac19,1 und iMac17,1). Die Datei bleibt unverändert. Seriennummern werden nicht angezeigt. Fehlt das Modell, bleibt der Bootloader sichtbar. Erneutes Einbinden aktualisiert den gespeicherten Wert.

![OpenCore · iMac19,1 · iMac17,1](Screenshots/SMBIOS.png)

Per Rechtsklick kannst du die EFI schreibgeschützt einbinden, Favoriten verwalten, Symbole auswählen und eine ZIP-Sicherung außerhalb der EFI erstellen. Halte die Sicherung privat, da sie Gerätekennungen enthalten kann. Der rote Befehl ⏏ trennt nur die EFI-Partition. Wirf das Gerät vor dem Abziehen separat aus.

## Erkennung und Updates

Die USB-Markierung zeigt die Verbindung an. Die Automatik erkennt macOS, Windows einschließlich UFSD_NTFS und Linux. Die blaue Flagge zeigt den erkannten Startpfad. Ein orangefarbener Punkt meldet Updates für erkannte OpenCore- oder Clover-Versionen. Die App installiert keine Bootloader.

Optional startet die App bei der Anmeldung. Die animierten Mitwirkenden erscheinen sieben Sekunden nach der Anmeldung für zehn Sekunden. Die App sucht standardmäßig nach Updates. Den Download startest du selbst.

| Laufwerke | Einstellungen und Mitwirkende |
| --- | --- |
| ![Laufwerke](Screenshots/Drives.png) | ![Einstellungen und Mitwirkende](Screenshots/Settings.png) |

[Symbolgalerie](Icons/README.md)

## Erstellen und testen

Entpacke das Projekt und öffne MagicEFIPlus.xcodeproj in Xcode 26 oder führe diese Befehle im Projektordner aus.

```sh
bash build.sh
bash Tests/ReleaseChecks.sh
build/Build/Products/Release/MagicEFIPlus.app/Contents/MacOS/MagicEFIPlus --test-windows
```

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
