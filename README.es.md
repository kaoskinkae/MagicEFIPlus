![MagicEFI Plus](Screenshots/Header.png)

[🇬🇧 English](README.md) · **🇪🇸 Español** · [🇫🇷 Français](README.fr.md) · [🇩🇪 Deutsch](README.de.md) · [🇮🇹 Italiano](README.it.md) · [🇵🇹 Português](README.pt.md) · [🇷🇺 Русский](README.ru.md) · [🇨🇳 简体中文](README.zh-Hans.md)

# MagicEFI Plus 0.8.19

Gestiona las particiones EFI de discos internos y USB desde la barra de menús de macOS.

[![Descargar aplicación universal](Screenshots/Download-es.svg)](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.19/MagicEFIPlus-0.8.19-build35-Universal.zip)

[Xcode](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.19/MagicEFIPlus-0.8.19-Source.zip) · [Historial](CHANGELOG.md) · [Informar de un error](https://github.com/kaoskinkae/MagicEFIPlus/issues/new) · [InsanelyMac](https://www.insanelymac.com/forum/topic/363532-magicefi-plus-086-%E2%80%93-efi-partitions-in-the-macos-menu-bar/)

**[Comparar herramientas para montar EFI →](COMPARISON.es.md)**

<a href="https://developer.apple.com/xcode/swiftui/"><img src="https://developer.apple.com/assets/elements/icons/swiftui/swiftui-96x96_2x.png" width="24" height="24" align="middle" alt="SwiftUI"> <strong>Desarrollado con SwiftUI</strong></a> · macOS 13.5+ · Intel / Apple Silicon

![OpenCore · iMac19,1 · iMac17,1](Screenshots/SMBIOS.png)

## Primeros pasos

Cierra la versión anterior, descomprime el ZIP y arrastra la aplicación a Aplicaciones. Abre MagicEFI Plus y pulsa la mantarraya. En Ajustes puedes elegir entre ocho idiomas, activar Glass y mostrar detalles. Tras cerrar el menú durante diez segundos volverás a Discos.

Gestiona las particiones EFI desde la barra de menús de macOS 13.5 o posterior. La aplicación universal incluye Intel y Apple Silicon. Está pensada principalmente para Hackintosh y Mac Intel. La detección de EFI externas en Apple Silicon aún requiere pruebas. La firma es ad hoc y la aplicación no está notarizada.

## Actualizaciones

MagicEFI Plus busca versiones estables al iniciar y cada 24 horas. Desde la 0.8.18, el aviso muestra los cambios publicados en GitHub. Pulsa «Actualizar ahora» para descargar y verificar la nueva versión. Cuando terminen las operaciones EFI, la aplicación se cerrará, se actualizará y volverá a abrirse. Si eliges «Más tarde», puedes retomar la actualización desde el menú. La opción «Descargar ZIP automáticamente» permite anticipar la descarga sin instalarla. La carpeta de la aplicación debe permitir escritura. La copia anterior se conserva en una carpeta oculta .MagicEFIPlus-… junto a la aplicación.

**¿Qué cambia en la 0.8.19?** El número entre paréntesis indica la compilación. Por ejemplo, la 0.8.18 (34) es posterior a la 0.8.18 (33). Desde la 0.8.19, el actualizador compara ambos números. Para comprobarlo, abre **Ajustes → Buscar actualizaciones**. Si aún usas la 0.8.15 o una anterior, instala el ZIP universal manualmente.

<img src="Screenshots/UpdateGuide.png" width="448" alt="Ejemplo de comprobación de versiones y pasos de actualización">

<details>
<summary>Identifica cada EFI</summary>

Monta la EFI para ver el modelo configurado en su archivo EFI/OC/config.plist. El SanDisk y el USB usan OpenCore 1.0.8, pero uno está configurado como iMac19,1 y el otro como iMac17,1. El archivo queda intacto. No se muestran números de serie. Si falta el modelo, verás solo el gestor. Vuelve a montar la EFI para actualizar el dato guardado.

Con el botón derecho puedes montar en modo de solo lectura, marcar favoritos, elegir iconos o crear una copia ZIP fuera de la EFI. Guarda la copia en privado porque puede contener identificadores. Para desmontar, pulsa ⏏ Desmontar EFI. Expulsa el dispositivo por separado antes de desconectarlo.

La etiqueta USB identifica la conexión. En modo automático se reconocen volúmenes de macOS, Windows (incluido UFSD_NTFS) y Linux. El indicador azul señala una coincidencia con la ruta de arranque. Un punto naranja avisa de nuevas versiones de OpenCore o Clover cuando se reconoce la versión instalada. La aplicación nunca instala esos gestores.

| Discos | Ajustes y créditos |
| --- | --- |
| ![Discos](Screenshots/Drives.png) | ![Ajustes y créditos](Screenshots/Settings.png) |

[Galería de iconos](Icons/README.md)

</details>

<details>
<summary>Compilación y pruebas</summary>

Extrae el proyecto y abre MagicEFIPlus.xcodeproj con Xcode 26 o ejecuta estos comandos desde la carpeta del proyecto.

```sh
bash build.sh
bash Tests/ReleaseChecks.sh
build/Build/Products/Release/MagicEFIPlus.app/Contents/MacOS/MagicEFIPlus --test-windows
```

</details>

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

## Preparar una versión

1. Incrementa MARKETING_VERSION (tres números separados por puntos) y CURRENT_PROJECT_VERSION en Debug y Release. Si MARKETING_VERSION coincide, el actualizador compara también CURRENT_PROJECT_VERSION.
2. Ejecuta `./Tools/package-release.sh` en macOS con Xcode. Compila, ejecuta las pruebas y genera el ZIP universal en `build/`.
3. Adjunta el ZIP sin cambiar el nombre a una versión estable de GitHub en `kaoskinkae/MagicEFIPlus` con la etiqueta indicada por el script. Comprueba que el campo digest del archivo en la API de GitHub coincide con el SHA-256 impreso. Prueba la descarga desde una versión anterior.
