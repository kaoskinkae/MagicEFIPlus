[🇬🇧 English](COMPARISON.md) · [🇪🇸 Español](COMPARISON.es.md) · [🇵🇹 Português](COMPARISON.pt.md) · [🇫🇷 Français](COMPARISON.fr.md) · **🇮🇹 Italiano** · [🇩🇪 Deutsch](COMPARISON.de.md) · [🇷🇺 Русский](COMPARISON.ru.md) · [🇨🇳 简体中文](COMPARISON.zh-Hans.md)

# Confronto tra strumenti per montare EFI

Come aprire nel Finder una partizione EFI nascosta (ESP) con pochi passaggi? Considero OpenCore con più dischi. Gestisco MagicEFI Plus e valuto le procedure documentate.

**MagicEFI Plus** e **MacEFIMounter** mostrano i dischi nella barra dei menu. Plus può mostrare lo SMBIOS configurato dopo il montaggio. Per smontare serve il clic destro. In **Hackintool** apri **Disks**. In **OpenCore Configurator** usa **Mount EFI** senza modificare la configurazione.

> **✓ MagicEFI Plus 0.8.15** · Prova di kaoskinkae su Intel con Tahoe 26.7.4  
> Montaggio e smontaggio di EFI interne e USB.

> **Tahoe · USB · [Finder](https://www.insanelymac.com/forum/topic/363532-magicefi-plus-086-%E2%80%93-efi-partitions-in-the-macos-menu-bar/?comment=2857643&do=findComment)**  
> Il Finder ha segnalato che **Preboot** poteva essere in uso durante l’espulsione dell’intero dispositivo USB. MagicEFI Plus ha smontato solo la EFI senza avvisi. Gli altri volumi sono rimasti collegati. Chiudi i file ed espelli l’intero dispositivo dal Finder prima di scollegarlo.

## Voto / 10

Facilità (4) + accesso (3) + semplicità (3). Comando diretto 4, azione separata 3, script 2. Barra dei menu 3, apertura di app o pannello 2. Strumento dedicato 3, pannello dischi 2, editor 1. Contano solo i passaggi aggiuntivi. Lingue e funzioni facoltative sono escluse.

L’accesso misura i passaggi. Mancano tempi confrontabili. Sullo stesso Mac con gli stessi dischi, chiudi ogni app e cronometra cinque avvii fino alla selezione del disco. Registra la mediana separatamente da montaggio e autenticazione. Il codice esaminato di MagicEFI 2.1.0 prevede una schermata iniziale di 10 secondi. Il dato deriva dal codice, senza cronometraggio. Un’attesa obbligatoria limita l’accesso a 1 punto. Una versione che ha fallito su Tahoe resta senza voto.

| Strumento e crediti | Accesso | Voto / 10 |
| --- | --- | ---: |
| MacEFIMounter | Barra dei menu | **10** (4+3+3) |
| ESP Mounter Pro Tahoe 3.0.2 | Barra dei menu | **10** (4+3+3) |
| MagicEFI Plus 0.8.15 | Menu compatto | **10** (4+3+3) |
| ESP Mounter | Menu o finestra | **10** (4+3+3) |
| Un-MountEFI | Azioni separate | **9** (3+3+3) |
| EFI-Mounter 1.2.0 | Elenco dischi | **9** (4+2+3) |
| MagicEFI 2.1.0 | Un pulsante | **8** (4+1+3) |
| MountEFI · chris1111 | App dedicata | **8** (3+2+3) |
| MountEFI · CorpNewt | Terminale o ID | **7** (2+2+3) |
| Hackintool 5.0.15 | Scheda Disks | **7** (3+2+2) |
| PartEFIMount | Script Bash | **7** (2+2+3) |
| Clover Configurator 5.30.0.0 | Pannello Mount EFI | **6** (3+2+1) |
| OpenCore Configurator 2.79.0.0 | Pannello Mount EFI | **6** (3+2+1) |
| OCAuxiliaryTools | Monta e apri plist | **6** (3+2+1) |
| ESP Mounter Pro 1.9.1 ⚠ | Menu a comparsa | — |
| EFI Mounter / v3 | Archivio | — |

## macOS · Tahoe

ESP Mounter Pro originale non funzionava sul mio Mac con Tahoe. [La patch di StefanAlMare](https://www.insanelymac.com/forum/topic/363094-esp-mounter-pro-tahoe/?comment=2856333&do=findComment) per 1.9.1 ha funzionato su Intel con Tahoe 26.6.1 secondo l’autore.

R = creazione del repository · P = traccia pubblica anche successiva · * = minimo della versione esaminata · A = Tahoe citato dall’autore · ? = da verificare · — = dati insufficienti. Il minimo non garantisce Tahoe.

| Strumento e crediti | Prima traccia | macOS | Tahoe |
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

¹ Collaboratore del forum. Il post sulla v3 risale al 2016.

[Segnala una prova](https://github.com/kaoskinkae/MagicEFIPlus/issues/new) · Indica versione, build di macOS, processore, disco e passaggi. Nascondi numeri di serie e UUID.

[← MagicEFI Plus](README.it.md) · [ESP Mounter Pro · Micky1979](https://github.com/kaoskinkae/ESP-Mounter-translate) · [MagicEFI · plvxt](https://plvxt.github.io/magicefi/)
