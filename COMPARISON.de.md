[🇬🇧 English](COMPARISON.md) · [🇪🇸 Español](COMPARISON.es.md) · [🇵🇹 Português](COMPARISON.pt.md) · [🇫🇷 Français](COMPARISON.fr.md) · [🇮🇹 Italiano](COMPARISON.it.md) · **🇩🇪 Deutsch** · [🇷🇺 Русский](COMPARISON.ru.md) · [🇨🇳 简体中文](COMPARISON.zh-Hans.md)

# EFI-Werkzeuge im Vergleich

Wie lässt sich eine versteckte EFI-Systempartition (ESP) mit wenigen Schritten im Finder öffnen? Ich betreue MagicEFI Plus und bewerte die dokumentierten Abläufe für OpenCore mit mehreren Laufwerken.

**MagicEFI Plus** und **MacEFIMounter** zeigen Laufwerke in der Menüleiste. Plus kann nach dem Einbinden das konfigurierte SMBIOS anzeigen. Zum Aushängen ist ein Rechtsklick nötig. In **Hackintool** öffne **Disks**, in **OpenCore Configurator** nutze **Mount EFI**. Die Konfiguration bleibt unverändert.

> **✓ MagicEFI Plus 0.8.15** · Test von kaoskinkae auf Intel mit Tahoe 26.7.4  
> Interne und USB-EFIs eingebunden und ausgehängt.

> **Tahoe · USB · [Finder](https://www.insanelymac.com/forum/topic/363532-magicefi-plus-086-%E2%80%93-efi-partitions-in-the-macos-menu-bar/?comment=2857643&do=findComment)**  
> Beim Auswerfen des gesamten USB-Geräts meldete der Finder, **Preboot** sei möglicherweise in Gebrauch. MagicEFI Plus hängte nur die EFI ohne Warnung aus. Die anderen Volumes blieben verbunden. Vor dem Abziehen Dateien schließen und das ganze Gerät im Finder auswerfen.

## Punkte / 10

Bedienung (4) + Zugriff (3) + Fokus (3). Direkte Steuerung 4, separate Aktion 3, Skript 2. Menüleiste 3, App oder Bereich öffnen 2. Spezialwerkzeug 3, Laufwerksansicht 2, Editor 1. Nur zusätzliche Schritte mindern die Wertung. Sprachen und optionale Funktionen zählen nicht.

Zugriff bewertet Schritte. Vergleichbare Startzeiten fehlen. Auf demselben Mac mit denselben Laufwerken die App jeweils beenden und fünf Starts bis zur Laufwerksauswahl messen. Den Median getrennt von Einbindung und Anmeldung angeben. Der geprüfte Code von MagicEFI 2.1.0 sieht einen Startbildschirm von 10 Sekunden vor. Die Angabe stammt aus dem Code, ohne Zeitmessung. Bei erzwungener Wartezeit gibt es für den Zugriff höchstens 1 Punkt. Eine unter Tahoe gescheiterte Version bleibt ohne Wertung.

| Werkzeug und Urheber | Zugriff | Punkte / 10 |
| --- | --- | ---: |
| MacEFIMounter | Menüleiste | **10** (4+3+3) |
| ESP Mounter Pro Tahoe 3.0.2 | Menüleiste | **10** (4+3+3) |
| MagicEFI Plus 0.8.15 | Kompaktmenü | **10** (4+3+3) |
| ESP Mounter | Menü oder Fenster | **10** (4+3+3) |
| Un-MountEFI | Getrennte Aktionen | **9** (3+3+3) |
| EFI-Mounter 1.2.0 | Laufwerksliste | **9** (4+2+3) |
| MagicEFI 2.1.0 | Eine Taste | **8** (4+1+3) |
| MountEFI · chris1111 | Eigene App | **8** (3+2+3) |
| MountEFI · CorpNewt | Terminal oder ID | **7** (2+2+3) |
| Hackintool 5.0.15 | Reiter Disks | **7** (3+2+2) |
| PartEFIMount | Bash-Skript | **7** (2+2+3) |
| Clover Configurator 5.30.0.0 | Mount EFI | **6** (3+2+1) |
| OpenCore Configurator 2.79.0.0 | Mount EFI | **6** (3+2+1) |
| OCAuxiliaryTools | ESP und plist öffnen | **6** (3+2+1) |
| ESP Mounter Pro 1.9.1 ⚠ | Menü | — |
| EFI Mounter / v3 | Archiv | — |

## macOS · Tahoe

Das ursprüngliche ESP Mounter Pro versagte auf meinem Tahoe-System. [Der Patch von StefanAlMare](https://www.insanelymac.com/forum/topic/363094-esp-mounter-pro-tahoe/?comment=2856333&do=findComment) für 1.9.1 funktionierte laut Autor auf Intel mit Tahoe 26.6.1.

R = Repository erstellt · P = eventuell späterer öffentlicher Beleg · * = Mindestversion des geprüften Builds · A = Autor nennt Tahoe · ? = ungeprüft · — = zu wenig Daten. Die Mindestversion garantiert keine Tahoe-Kompatibilität.

| Werkzeug und Urheber | Erster Beleg | macOS | Tahoe |
| --- | --- | --- | --- |
| [EFI Mounter / v3](https://www.hackintosh-forum.de/forum/thread/8983-efi-mounter/) · DoeJohn¹ | 2014-08-16 P | — | ? |
| [Clover Configurator 5.30.0.0](https://mackie100projects.altervista.org/clover-configurator/) · mackie100 | 2015-05-02 P | 10.10+ * | ? |
| [ESP Mounter Pro 1.9.1](https://www.insanelymac.com/forum/files/file/566-esp-mounter-pro/) · Micky1979 · InsanelyMac | 2016-06-15 P | 10.9+ | ⚠ |
| [MountEFI](https://github.com/corpnewt/MountEFI) · CorpNewt | 2016-08-28 R | macOS | ? |
| [Hackintool 5.0.15](https://github.com/benbaker76/Hackintool) · Ben Baker | 2019-05-01 R | 12+ * | A |
| [OpenCore Configurator 2.79.0.0](https://mackie100projects.altervista.org/opencore-configurator/) · mackie100 | 2019-05-06 P | 10.11+ * | ? |
| [OCAuxiliaryTools](https://github.com/ic005k/OCAuxiliaryTools) · ic005k | 2020-08-04 R | macOS | ? |
| [MountEFI](https://github.com/chris1111/MountEFI) · chris1111 · jackluke | 2022-05-06 R | 10.13–12 | ? |
| [Un-MountEFI](https://github.com/chris1111/Un-MountEFI) · chris1111 · RehabMan · Clover | 2022-11-29 R | 10.8–13 | ? |
| [PartEFIMount](https://github.com/chris1111/PartEFIMount) · chris1111 · RehabMan · Clover | 2024-12-24 R | macOS | ? |
| [MacEFIMounter](https://github.com/chris1111/MacEFIMounter) · chris1111 · Clover | 2025-08-16 R | 11.5–26 | A |
| [MagicEFI 2.1.0](https://www.insanelymac.com/forum/topic/361643-magicefi-manage-your-esp-partitions-like-a-pro-works-on-tahoe/) · plvxt | 2025-09-06 P | 10.15+ * | A |
| [ESP Mounter Pro Tahoe 3.0.2](https://github.com/StefanAlMare/ESP-Mounter-Pro-Tahoe-Patch) · StefanAlMare | 2026-08-15 R | 13+ | A |
| [EFI-Mounter 1.2.0](https://github.com/luyfapp/EFI-Mounter) · luyfapp | 2026-10-04 R | 11+ | ? |
| [MagicEFI Plus 0.8.15](https://github.com/kaoskinkae/MagicEFIPlus) · kaoskinkae | 2026-12-14 R | 13.5+ * | ✓ |
| [ESP Mounter](https://macmeup.com/esp-mounter/) · MacMeUp | — | 11+ | ? |

¹ Forenbeitrag. Der Beitrag zu v3 stammt von 2016.

[Test melden](https://github.com/kaoskinkae/MagicEFIPlus/issues/new) · Version, macOS-Build, Prozessor, Laufwerk und Schritte angeben. Seriennummern und UUIDs entfernen.

[← MagicEFI Plus](README.de.md) · [ESP Mounter Pro · Micky1979](https://github.com/kaoskinkae/ESP-Mounter-translate) · [MagicEFI · plvxt](https://plvxt.github.io/magicefi/)
