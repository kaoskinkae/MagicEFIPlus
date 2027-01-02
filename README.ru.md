![MagicEFI Plus](Screenshots/Header.png)

[🇬🇧 English](README.md) · [🇪🇸 Español](README.es.md) · [🇫🇷 Français](README.fr.md) · [🇩🇪 Deutsch](README.de.md) · [🇮🇹 Italiano](README.it.md) · [🇵🇹 Português](README.pt.md) · **🇷🇺 Русский** · [🇨🇳 简体中文](README.zh-Hans.md)

# MagicEFI Plus 0.8.25

Управляйте разделами EFI на внутренних и USB-дисках из строки меню macOS.

[![Скачать универсальное приложение](Screenshots/Download-ru.svg)](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.25/MagicEFIPlus-0.8.25-build41-Universal.zip)

[Xcode](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.25/MagicEFIPlus-0.8.25-Source.zip) · [История версий](CHANGELOG.md) · [Сообщить об ошибке](https://github.com/kaoskinkae/MagicEFIPlus/issues/new) · [InsanelyMac](https://www.insanelymac.com/forum/topic/363532-magicefi-plus-086-%E2%80%93-efi-partitions-in-the-macos-menu-bar/)

**[Сравнение утилит для подключения EFI →](COMPARISON.ru.md)**

<a href="https://developer.apple.com/xcode/swiftui/"><img src="https://developer.apple.com/assets/elements/icons/swiftui/swiftui-96x96_2x.png" width="24" height="24" align="middle" alt="SwiftUI"> <strong>Разработано с помощью SwiftUI</strong></a> · macOS 13.5+ · Intel / Apple Silicon

![OpenCore · iMac19,1 · iMac17,1](Screenshots/SMBIOS.png)

## Начало работы

Закройте предыдущую версию, распакуйте ZIP и перенесите приложение в «Программы». Запустите его и нажмите на значок ската. В настройках можно выбрать один из восьми языков, включить эффект Glass и сведения о дисках. Через десять секунд после закрытия меню снова откроется на списке дисков при следующем нажатии.

Управляйте разделами EFI из строки меню macOS 13.5 и новее. Универсальная сборка для Intel и Apple Silicon предназначена прежде всего для Hackintosh и Mac с Intel. Обнаружение внешних EFI на Apple Silicon требует проверки. Приложение имеет подпись ad hoc и не прошло нотариальную проверку Apple.

## Обновления

При запуске и каждые 15 минут приложение проверяет обновления и показывает список изменений. Выберите «Обновить сейчас» для проверки обновления и автоматического перезапуска после завершения операций EFI или «Позже», чтобы отложить установку.

<details>
<summary>Как различать разделы EFI</summary>

Смонтируйте раздел EFI, чтобы увидеть модель из EFI/OC/config.plist. На SanDisk и USB-накопителе установлен OpenCore 1.0.8, но модели разные — iMac19,1 и iMac17,1. Файл остаётся без изменений, серийные номера скрыты. Если модель не определена, виден только загрузчик. Для обновления сохранённых данных смонтируйте раздел повторно.

Щёлкните правой кнопкой мыши, чтобы смонтировать раздел только для чтения, выбрать значок, добавить диск в избранное или сохранить ZIP-копию за пределами EFI. Храните её в секрете, поскольку она может содержать идентификаторы. Красная команда ⏏ отключает только раздел EFI. Перед отсоединением извлеките устройство отдельно.

Метка USB указывает тип подключения. Автоматически распознаются macOS, Windows (включая UFSD_NTFS) и Linux. Синий флажок отмечает найденный путь загрузки. Оранжевая точка сообщает об обновлениях распознанных версий OpenCore или Clover. Приложение не устанавливает загрузчики.

| Диски | Настройки и авторы |
| --- | --- |
| ![Диски](Screenshots/Drives.png) | ![Настройки и авторы](Screenshots/Settings.png) |

[Галерея значков](Icons/README.md)

</details>

<details>
<summary>Сборка и тесты</summary>

Распакуйте проект и откройте MagicEFIPlus.xcodeproj в Xcode 26 или выполните команды в папке проекта.

```sh
bash build.sh
bash Tests/ReleaseChecks.sh
build/Build/Products/Release/MagicEFIPlus.app/Contents/MacOS/MagicEFIPlus --test-windows
```

</details>

## Участники · 3

| | Участники | MagicEFI Plus |
|:---:|:---|:---|
| <a href="https://github.com/kaoskinkae"><img src="https://github.com/kaoskinkae.png?size=96" width="44" height="44" alt=""></a> | **[kaoskinkae](https://github.com/kaoskinkae)** | Идея, дизайн и тестирование на реальном оборудовании |
| <a href="https://github.com/kgp-macPro"><img src="https://github.com/kgp-macPro.png?size=96" width="44" height="44" alt=""></a> | **[KGP](https://github.com/kgp-macPro)** | Значки дисков |
| <a href="https://openai.com/codex/"><img src="https://github.com/openai.png?size=96" width="44" height="44" alt="OpenAI"></a> | **[OpenAI Codex](https://openai.com/codex/)** | Помощь с разработкой на SwiftUI, отладкой и автоматизацией тестов |

## Оригинальная идея

[**plvxt**](https://plvxt.github.io/magicefi/) создала MagicEFI и вдохновила нас на эту независимую реализацию.

Код · [MIT](LICENSE)

Значки KGP для некоммерческого использования · [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/) · [Credits.txt](Credits.txt)
