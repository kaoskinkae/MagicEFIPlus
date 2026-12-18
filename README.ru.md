![MagicEFI Plus](Screenshots/Header.png)

[🇬🇧 English](README.md) · [🇪🇸 Español](README.es.md) · [🇫🇷 Français](README.fr.md) · [🇩🇪 Deutsch](README.de.md) · [🇮🇹 Italiano](README.it.md) · [🇵🇹 Português](README.pt.md) · **🇷🇺 Русский** · [🇨🇳 简体中文](README.zh-Hans.md)

# MagicEFI Plus 0.8.15

<a href="https://developer.apple.com/xcode/swiftui/"><img src="https://developer.apple.com/assets/elements/icons/swiftui/swiftui-96x96_2x.png" width="32" height="32" align="middle" alt="SwiftUI"> <strong>Разработано с помощью SwiftUI</strong></a>

[**Скачать универсальное приложение**](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.15/MagicEFIPlus-0.8.15-Universal.zip) · [Проект Xcode](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.15/MagicEFIPlus-0.8.15-Source.zip) · [Описание выпуска](https://github.com/kaoskinkae/MagicEFIPlus/releases/tag/v0.8.15)

Управляйте разделами EFI из строки меню macOS 13.5 и новее. Универсальная сборка для Intel и Apple Silicon предназначена прежде всего для Hackintosh и Mac с Intel. Обнаружение внешних EFI на Apple Silicon требует проверки. Приложение имеет подпись ad hoc и не прошло нотариальную проверку Apple.

Закройте предыдущую версию, распакуйте ZIP и перенесите приложение в «Программы». Запустите его и нажмите на значок ската. В настройках можно выбрать один из восьми языков, включить эффект Glass и сведения о дисках. Через десять секунд после закрытия меню снова откроется на списке дисков при следующем нажатии.

## 0.8.14 · Как различать разделы EFI

Смонтируйте раздел EFI, чтобы увидеть модель из EFI/OC/config.plist. На SanDisk и USB-накопителе установлен OpenCore 1.0.8, но модели разные — iMac19,1 и iMac17,1. Файл остаётся без изменений, серийные номера скрыты. Если модель не определена, виден только загрузчик. Для обновления сохранённых данных смонтируйте раздел повторно.

![OpenCore · iMac19,1 · iMac17,1](Screenshots/SMBIOS.png)

Щёлкните правой кнопкой мыши, чтобы смонтировать раздел только для чтения, выбрать значок, добавить диск в избранное или сохранить ZIP-копию за пределами EFI. Храните её в секрете, поскольку она может содержать идентификаторы. Красная команда ⏏ отключает только раздел EFI. Перед отсоединением извлеките устройство отдельно.

## Распознавание и обновления

Метка USB указывает тип подключения. Автоматически распознаются macOS, Windows (включая UFSD_NTFS) и Linux. Синий флажок отмечает найденный путь загрузки. Оранжевая точка сообщает об обновлениях распознанных версий OpenCore или Clover. Приложение не устанавливает загрузчики.

Можно включить запуск при входе и анимированные титры. Они появляются через семь секунд после входа и исчезают через десять секунд. Проверка обновлений приложения включена по умолчанию. Загрузка выполняется вручную.

| Диски | Настройки и авторы |
| --- | --- |
| ![Диски](Screenshots/Drives.png) | ![Настройки и авторы](Screenshots/Settings.png) |

[Галерея значков](Icons/README.md)

## Сборка и тесты

Распакуйте проект и откройте MagicEFIPlus.xcodeproj в Xcode 26 или выполните команды в папке проекта.

```sh
bash build.sh
bash Tests/ReleaseChecks.sh
build/Build/Products/Release/MagicEFIPlus.app/Contents/MacOS/MagicEFIPlus --test-windows
```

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
