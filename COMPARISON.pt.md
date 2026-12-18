[🇬🇧 English](COMPARISON.md) · [🇪🇸 Español](COMPARISON.es.md) · **🇵🇹 Português** · [🇫🇷 Français](COMPARISON.fr.md) · [🇮🇹 Italiano](COMPARISON.it.md) · [🇩🇪 Deutsch](COMPARISON.de.md) · [🇷🇺 Русский](COMPARISON.ru.md) · [🇨🇳 简体中文](COMPARISON.zh-Hans.md)

# Comparar ferramentas para montar EFI

Qual ferramenta abre uma partição EFI oculta (ESP) no Finder com menos esforço? Consideramos o uso do OpenCore com vários discos. Sou responsável pelo MagicEFI Plus. A avaliação é editorial e segue os procedimentos documentados.

**MagicEFI Plus** e **MacEFIMounter** mostram os discos na barra de menus. O Plus pode mostrar o SMBIOS configurado após a montagem. Para desmontar, use o botão direito. No **Hackintool**, abra **Disks**. No **OpenCore Configurator**, use **Mount EFI** sem editar a configuração.

> **✓ MagicEFI Plus 0.8.15** · Teste de kaoskinkae em Intel com Tahoe 26.7.4  
> Montagem e desmontagem de EFIs internas e USB.

> **Tahoe · USB · [Finder](https://www.insanelymac.com/forum/topic/363532-magicefi-plus-086-%E2%80%93-efi-partitions-in-the-macos-menu-bar/?comment=2857643&do=findComment)**  
> O Finder avisou que **Preboot** poderia estar em uso ao ejetar o dispositivo USB inteiro. O MagicEFI Plus desmontou apenas a EFI sem o aviso. Os outros volumes continuaram conectados. Feche os arquivos e ejete o dispositivo inteiro pelo Finder antes de desconectá-lo.

## Nota / 10

Facilidade (4) + acesso (3) + foco (3). Controle direto 4, ação separada 3, script 2. Barra de menus 3, abrir aplicativo ou painel 2. Ferramenta dedicada 3, painel de discos 2, editor 1. Só os passos extras reduzem a nota. Idiomas e recursos opcionais ficam de fora.

O acesso mede passos. Faltam tempos comparáveis. No mesmo Mac com os mesmos discos, encerre cada aplicativo e cronometre cinco inicializações até poder selecionar o disco. Registre a mediana separada da montagem e autenticação. O código examinado do MagicEFI 2.1.0 programa uma apresentação inicial de 10 segundos. É uma espera prevista no código, sem cronometragem. Uma espera obrigatória limita o acesso a 1 ponto. Versões que falharam no Tahoe ficam sem nota.

| Ferramenta e créditos | Acesso | Nota / 10 |
| --- | --- | ---: |
| MacEFIMounter | Barra de menus | **10** (4+3+3) |
| ESP Mounter Pro Tahoe 3.0.2 | Barra de menus | **10** (4+3+3) |
| MagicEFI Plus 0.8.15 | Menu compacto | **10** (4+3+3) |
| ESP Mounter | Menu ou janela | **10** (4+3+3) |
| Un-MountEFI | Ações separadas | **9** (3+3+3) |
| EFI-Mounter 1.2.0 | Lista de discos | **9** (4+2+3) |
| MagicEFI 2.1.0 | Um botão | **8** (4+1+3) |
| MountEFI · chris1111 | Aplicativo dedicado | **8** (3+2+3) |
| MountEFI · CorpNewt | Terminal ou ID | **7** (2+2+3) |
| Hackintool 5.0.15 | Aba Disks | **7** (3+2+2) |
| PartEFIMount | Script Bash | **7** (2+2+3) |
| Clover Configurator 5.30.0.0 | Painel Mount EFI | **6** (3+2+1) |
| OpenCore Configurator 2.79.0.0 | Painel Mount EFI | **6** (3+2+1) |
| OCAuxiliaryTools | Montar ESP e abrir plist | **6** (3+2+1) |
| ESP Mounter Pro 1.9.1 ⚠ | Menu suspenso | — |
| EFI Mounter / v3 | Registro histórico | — |

## macOS · Tahoe

O ESP Mounter Pro original falhou no meu Mac com Tahoe. [A correção de Stefanalmare](https://www.insanelymac.com/forum/topic/363094-esp-mounter-pro-tahoe/?comment=2856333&do=findComment) para 1.9.1 funcionou em Intel com Tahoe 26.6.1 segundo o autor.

R = criação do repositório · P = registro público, talvez posterior · * = mínimo da versão examinada · A = autor menciona Tahoe · ? = sem confirmação · — = dados insuficientes. O mínimo não garante Tahoe.

| Ferramenta e créditos | Registro | macOS | Tahoe |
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

¹ Colaborador do fórum. A publicação da v3 é de 2016.

[Relatar um teste](https://github.com/kaoskinkae/MagicEFIPlus/issues/new) · Informe versão, compilação do macOS, processador, tipo de disco e passos. Remova números de série e UUIDs.

[← MagicEFI Plus](README.pt.md) · [ESP Mounter Pro · Micky1979](https://github.com/kaoskinkae/ESP-Mounter-translate) · [MagicEFI · plvxt](https://plvxt.github.io/magicefi/)
