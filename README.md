# MagicEFI Plus · BETA BETA BETA

[**Descargar la aplicación universal · Download the universal app**](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.6.2-beta/MagicEFIPlus-0.6.2-beta-Universal.zip) · [Release notes](https://github.com/kaoskinkae/MagicEFIPlus/releases/tag/v0.6.2-beta)

Utilidad de barra de menús para macOS 13.5 o posterior. Abre la aplicación y pulsa la mantarraya para ver las particiones EFI. El engranaje permite mostrar los créditos al iniciar.

A native SwiftUI menu bar utility for Intel and Apple Silicon. Click the manta ray to list EFI partitions, open mounted volumes in Finder and check for OpenCore. The interface is in Spanish.

## Descripciones opcionales · Optional drive details

En **Ajustes → Mostrar descripción de los discos**, elige entre dos vistas. La aplicación recuerda tu elección.

- **Activado de forma predeterminada**. Consulta el sistema y el formato de los volúmenes accesibles. Muestra una línea adicional con el resultado.
- **Desactivado**. Omite esas consultas y compacta cada fila. Conserva el modelo, el identificador EFI, el estado de montaje y la detección de OpenCore. Reutiliza el icono guardado o muestra uno genérico si todavía no lo conoce. Vuelve a activar la opción para actualizar los iconos y comprobar el sistema activo.

En una prueba local con cinco discos, la lectura tardó 3,50 s con descripciones y 2,13 s sin ellas. Los tiempos dependen del equipo.

Turn off **Mostrar descripción de los discos** in Settings to skip OS and filesystem checks. Compact rows reuse cached drive artwork when available. Turn it back on to refresh system details.

| Descripción activada · Details on | Modo rápido · Details off |
| --- | --- |
| ![Ajustes con descripción](Capturas/settings-dark.png) | ![Ajustes sin descripción](Capturas/fast-settings-dark.png) |
| ![Lista detallada](Capturas/disks-dark.png) | ![Lista compacta](Capturas/compact-dark.png) |

## Discos · Drives

| Claro · Light | Oscuro · Dark |
| --- | --- |
| ![Discos en modo claro](Capturas/disks-light.png) | ![Discos en modo oscuro](Capturas/disks-dark.png) |

## Ajustes · Settings

| Claro · Light | Oscuro · Dark |
| --- | --- |
| ![Ajustes en modo claro](Capturas/settings-light.png) | ![Ajustes en modo oscuro](Capturas/settings-dark.png) |

## Modo rápido · Compact view

| Ajustes · Settings | Discos · Drives |
| --- | --- |
| ![Modo rápido](Capturas/fast-settings-light.png) | ![Lista compacta](Capturas/compact-light.png) |

## Créditos · Credits

| Claro · Light | Oscuro · Dark |
| --- | --- |
| ![Créditos en modo claro](Capturas/credits-light.png) | ![Créditos en modo oscuro](Capturas/credits-dark.png) |

Capturas de la interfaz con datos de ejemplo. Screenshots use sample drives.

## Testing

Intel disk enumeration has been tested. Testing on Apple Silicon and mount/unmount validation are pending. The app is ad hoc signed and not notarized. Start with the drive list. Mounting or unmounting requires administrator approval. Back up your EFI before making any changes.

OpenCore means that EFI/OC/OpenCore.efi was detected or previously seen on that partition. It does not identify the active bootloader. OS and filesystem labels are indicative and may reflect only one partition per physical disk.

## Acknowledgements

Independent implementation inspired by [MagicEFI by plvxt](https://www.insanelymac.com/forum/topic/361643-magicefi-manage-your-esp-partitions-like-a-pro-works-on-tahoe/). SwiftUI migration reference: [About This Hack by perez987](https://github.com/perez987/About-This-Hack).

**Drive icons by KGP (kgp-macPro)** from [Tahoe Drive Icons Pack](https://github.com/kgp-macPro/Tahoe-Drive-Icons-Pack). Unmodified artwork under [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/). Non-commercial use. See Credits.txt for the asset list.
