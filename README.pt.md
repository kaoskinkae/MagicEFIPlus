![MagicEFI Plus](Screenshots/Header.png)

[🇬🇧 English](README.md) · [🇪🇸 Español](README.es.md) · [🇫🇷 Français](README.fr.md) · [🇩🇪 Deutsch](README.de.md) · [🇮🇹 Italiano](README.it.md) · **🇵🇹 Português** · [🇷🇺 Русский](README.ru.md) · [🇨🇳 简体中文](README.zh-Hans.md)

# MagicEFI Plus 0.8.15

<a href="https://developer.apple.com/xcode/swiftui/"><img src="https://developer.apple.com/assets/elements/icons/swiftui/swiftui-96x96_2x.png" width="32" height="32" align="middle" alt="SwiftUI"> <strong>Desenvolvido com SwiftUI</strong></a>

[**Transferir aplicação universal**](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.15/MagicEFIPlus-0.8.15-Universal.zip) · [Projeto Xcode](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.15/MagicEFIPlus-0.8.15-Source.zip) · [Notas da versão](https://github.com/kaoskinkae/MagicEFIPlus/releases/tag/v0.8.15)

Gira as partições EFI na barra de menus do macOS 13.5 ou posterior. A aplicação universal inclui Intel e Apple Silicon e destina-se sobretudo a Hackintosh e Mac Intel. A deteção de partições EFI externas em Apple Silicon ainda requer testes. Assinatura ad hoc, sem notarização da Apple.

Feche a versão anterior, extraia o ZIP e mova a aplicação para Aplicações. Abra-a e clique na raia-manta. Nas definições pode escolher entre oito idiomas, ativar o efeito Glass e ver detalhes. Se fechar o menu durante dez segundos, este volta à lista de discos.

## 0.8.14 · Identificar cada EFI

Monte a EFI para ver o modelo indicado em EFI/OC/config.plist. O SanDisk e a pen USB usam OpenCore 1.0.8 com modelos diferentes, iMac19,1 e iMac17,1. O ficheiro fica intacto e os números de série não são apresentados. Se faltar o modelo, aparece apenas o gestor de arranque. Monte novamente a EFI para atualizar o valor guardado.

![OpenCore · iMac19,1 · iMac17,1](Screenshots/SMBIOS.png)

Com o botão direito pode montar em modo só de leitura, gerir favoritos, escolher ícones e criar uma cópia ZIP fora da EFI. Guarde-a em privado porque pode incluir identificadores. O comando vermelho ⏏ desmonta apenas a EFI. Ejete o dispositivo antes de o desligar.

## Deteção e atualizações

A etiqueta USB identifica a ligação. O modo automático reconhece macOS, Windows (incluindo UFSD_NTFS) e Linux. A bandeira azul assinala o caminho de arranque identificado. Um ponto laranja indica atualizações para versões reconhecidas do OpenCore ou Clover. A aplicação nunca instala gestores de arranque.

Pode ativar o arranque ao iniciar sessão e os créditos animados. Surgem sete segundos após o início de sessão e fecham dez segundos depois. A procura de atualizações está ativa por predefinição. A transferência é manual.

| Discos | Definições e créditos |
| --- | --- |
| ![Discos](Screenshots/Drives.png) | ![Definições e créditos](Screenshots/Settings.png) |

[Galeria de ícones](Icons/README.md)

## Compilação e testes

Extraia o projeto e abra MagicEFIPlus.xcodeproj no Xcode 26 ou execute estes comandos na pasta do projeto.

```sh
bash build.sh
bash Tests/ReleaseChecks.sh
build/Build/Products/Release/MagicEFIPlus.app/Contents/MacOS/MagicEFIPlus --test-windows
```

## Colaboradores · 3

| | Colaboradores | MagicEFI Plus |
|:---:|:---|:---|
| <a href="https://github.com/kaoskinkae"><img src="https://github.com/kaoskinkae.png?size=96" width="44" height="44" alt=""></a> | **[kaoskinkae](https://github.com/kaoskinkae)** | Criação, design e testes em equipamento real |
| <a href="https://github.com/kgp-macPro"><img src="https://github.com/kgp-macPro.png?size=96" width="44" height="44" alt=""></a> | **[KGP](https://github.com/kgp-macPro)** | Ícones de discos |
| <a href="https://openai.com/codex/"><img src="https://github.com/openai.png?size=96" width="44" height="44" alt="OpenAI"></a> | **[OpenAI Codex](https://openai.com/codex/)** | Apoio em SwiftUI, depuração e testes automáticos |

## Ideia original

[**plvxt**](https://plvxt.github.io/magicefi/) criou o MagicEFI e inspirou esta implementação independente.

Código · [MIT](LICENSE)

Ícones de KGP para uso não comercial · [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/) · [Credits.txt](Credits.txt)
