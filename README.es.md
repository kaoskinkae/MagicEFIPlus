![MagicEFI Plus](Screenshots/Header.png)

[🇬🇧 English](README.md) · **🇪🇸 Español** · [🇫🇷 Français](README.fr.md) · [🇩🇪 Deutsch](README.de.md) · [🇮🇹 Italiano](README.it.md) · [🇵🇹 Português](README.pt.md) · [🇷🇺 Русский](README.ru.md) · [🇨🇳 简体中文](README.zh-Hans.md)

# MagicEFI Plus 0.8.15

<a href="https://developer.apple.com/xcode/swiftui/"><img src="https://developer.apple.com/assets/elements/icons/swiftui/swiftui-96x96_2x.png" width="32" height="32" align="middle" alt="SwiftUI"> <strong>Desarrollado con SwiftUI</strong></a>

[**Descargar aplicación universal**](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.15/MagicEFIPlus-0.8.15-Universal.zip) · [Proyecto de Xcode](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.15/MagicEFIPlus-0.8.15-Source.zip) · [Notas de la versión](https://github.com/kaoskinkae/MagicEFIPlus/releases/tag/v0.8.15)

Gestiona las particiones EFI desde la barra de menús de macOS 13.5 o posterior. La aplicación universal incluye Intel y Apple Silicon. Está pensada principalmente para Hackintosh y Mac Intel. La detección de EFI externas en Apple Silicon aún requiere pruebas. La firma es ad hoc y la aplicación no está notarizada.

Cierra la versión anterior, descomprime el ZIP y arrastra la aplicación a Aplicaciones. Abre MagicEFI Plus y pulsa la mantarraya. En Ajustes puedes elegir entre ocho idiomas, activar Glass y mostrar detalles. Tras cerrar el menú durante diez segundos volverás a Discos.

## 0.8.14 · Identifica cada EFI

Monta la EFI para ver el modelo configurado en su archivo EFI/OC/config.plist. El SanDisk y el USB usan OpenCore 1.0.8, pero uno está configurado como iMac19,1 y el otro como iMac17,1. El archivo queda intacto. No se muestran números de serie. Si falta el modelo, verás solo el gestor. Vuelve a montar la EFI para actualizar el dato guardado.

![OpenCore · iMac19,1 · iMac17,1](Screenshots/SMBIOS.png)

Con el botón derecho puedes montar en modo de solo lectura, marcar favoritos, elegir iconos o crear una copia ZIP fuera de la EFI. Guarda la copia en privado porque puede contener identificadores. Para desmontar, pulsa ⏏ Desmontar EFI. Expulsa el dispositivo por separado antes de desconectarlo.

## Detección y actualizaciones

La etiqueta USB identifica la conexión. En modo automático se reconocen volúmenes de macOS, Windows (incluido UFSD_NTFS) y Linux. El indicador azul señala una coincidencia con la ruta de arranque. Un punto naranja avisa de nuevas versiones de OpenCore o Clover cuando se reconoce la versión instalada. La aplicación nunca instala esos gestores.

Puedes activar el arranque de la aplicación al iniciar sesión y los créditos animados, que aparecen siete segundos después de iniciar sesión y se cierran a los diez. La comprobación de versiones de la aplicación está activada por defecto. La descarga es manual.

| Discos | Ajustes y créditos |
| --- | --- |
| ![Discos](Screenshots/Drives.png) | ![Ajustes y créditos](Screenshots/Settings.png) |

[Galería de iconos](Icons/README.md)

## Compilación y pruebas

Extrae el proyecto y abre MagicEFIPlus.xcodeproj con Xcode 26 o ejecuta estos comandos desde la carpeta del proyecto.

```sh
bash build.sh
bash Tests/ReleaseChecks.sh
build/Build/Products/Release/MagicEFIPlus.app/Contents/MacOS/MagicEFIPlus --test-windows
```

## Colaboradores · 3

| | Colaboradores | MagicEFI Plus |
|:---:|:---|:---|
| <a href="https://github.com/kaoskinkae"><img src="https://github.com/kaoskinkae.png?size=96" width="44" height="44" alt=""></a> | **[kaoskinkae](https://github.com/kaoskinkae)** | Diseño, creación y pruebas en equipos reales |
| <a href="https://github.com/kgp-macPro"><img src="https://github.com/kgp-macPro.png?size=96" width="44" height="44" alt=""></a> | **[KGP](https://github.com/kgp-macPro)** | Iconos de disco |
| <a href="https://openai.com/codex/"><img src="https://github.com/openai.png?size=96" width="44" height="44" alt="OpenAI"></a> | **[OpenAI Codex](https://openai.com/codex/)** | Asistencia con SwiftUI, depuración y pruebas automatizadas |

## Idea original

[**plvxt**](https://plvxt.github.io/magicefi/) creó MagicEFI e inspiró esta implementación independiente.

Código · [MIT](LICENSE)

Iconos de KGP para uso no comercial · [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/) · [Credits.txt](Credits.txt)
