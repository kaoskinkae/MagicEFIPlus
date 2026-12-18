[🇬🇧 English](COMPARISON.md) · [🇪🇸 Español](COMPARISON.es.md) · [🇵🇹 Português](COMPARISON.pt.md) · [🇫🇷 Français](COMPARISON.fr.md) · [🇮🇹 Italiano](COMPARISON.it.md) · [🇩🇪 Deutsch](COMPARISON.de.md) · **🇷🇺 Русский** · [🇨🇳 简体中文](COMPARISON.zh-Hans.md)

# Сравнение утилит для подключения EFI

Как проще открыть скрытый системный раздел EFI (ESP) в Finder? Рассмотрим OpenCore с несколькими дисками. Я разрабатываю MagicEFI Plus. Оценки отражают моё мнение о документированных действиях.

**MagicEFI Plus** и **MacEFIMounter** показывают диски в строке меню. После подключения Plus может показать настроенный SMBIOS. Для отключения нужен щелчок правой кнопкой. В **Hackintool** откройте **Disks**, в **OpenCore Configurator** выберите **Mount EFI**. Менять настройки не требуется.

> **✓ MagicEFI Plus 0.8.15** · Проверил kaoskinkae на Intel с Tahoe 26.7.4  
> Подключение и отключение EFI на внутренних и USB-дисках.

> **Tahoe · USB · [Finder](https://www.insanelymac.com/forum/topic/363532-magicefi-plus-086-%E2%80%93-efi-partitions-in-the-macos-menu-bar/?comment=2857643&do=findComment)**  
> При извлечении всего USB-устройства Finder предупредил, что **Preboot** может использоваться. MagicEFI Plus отключила только EFI без предупреждения. Остальные тома остались подключены. Закройте файлы и извлеките всё устройство в Finder перед отсоединением.

## Баллы / 10

Удобство (4) + доступ (3) + простота (3). Прямая команда 4, отдельное действие 3, скрипт 2. Строка меню 3, запуск приложения или панели 2. Специальная утилита 3, панель дисков 2, редактор 1. Баллы снижаются за лишние шаги. Языки и необязательные функции не учитываются.

Доступ оценивается по действиям. Сопоставимых замеров времени нет. На одном Mac с одинаковыми дисками завершайте приложение и пять раз измерьте время запуска до доступности выбора диска. Укажите медиану отдельно от подключения и авторизации. В проверенном коде MagicEFI 2.1.0 предусмотрена заставка на 10 секунд. Это задержка в коде, без замера времени. Обязательное ожидание ограничивает доступ одним баллом. Сборка со сбоем в Tahoe остаётся без оценки.

| Программа и авторы | Доступ | Баллы / 10 |
| --- | --- | ---: |
| MacEFIMounter | Строка меню | **10** (4+3+3) |
| ESP Mounter Pro Tahoe 3.0.2 | Строка меню | **10** (4+3+3) |
| MagicEFI Plus 0.8.15 | Компактное меню | **10** (4+3+3) |
| ESP Mounter | Меню или окно | **10** (4+3+3) |
| Un-MountEFI | Раздельные команды | **9** (3+3+3) |
| EFI-Mounter 1.2.0 | Список дисков | **9** (4+2+3) |
| MagicEFI 2.1.0 | Одна кнопка | **8** (4+1+3) |
| MountEFI · chris1111 | Утилита | **8** (3+2+3) |
| MountEFI · CorpNewt | Терминал или ID | **7** (2+2+3) |
| Hackintool 5.0.15 | Вкладка Disks | **7** (3+2+2) |
| PartEFIMount | Скрипт Bash | **7** (2+2+3) |
| Clover Configurator 5.30.0.0 | Панель Mount EFI | **6** (3+2+1) |
| OpenCore Configurator 2.79.0.0 | Панель Mount EFI | **6** (3+2+1) |
| OCAuxiliaryTools | ESP и plist | **6** (3+2+1) |
| ESP Mounter Pro 1.9.1 ⚠ | Меню | — |
| EFI Mounter / v3 | Архив | — |

## macOS · Tahoe

Исходная ESP Mounter Pro не работала у меня в Tahoe. По словам StefanAlMare, [его исправление](https://www.insanelymac.com/forum/topic/363094-esp-mounter-pro-tahoe/?comment=2856333&do=findComment) для 1.9.1 работало на Intel с Tahoe 26.6.1.

R = создание репозитория · P = публикация, возможно более поздняя · * = минимум для проверенной сборки · A = автор упоминает Tahoe · ? = не проверено · — = мало данных. Минимум не гарантирует работу в Tahoe.

| Программа и авторы | Первая запись | macOS | Tahoe |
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

¹ Участник форума. Сообщение о v3 датировано 2016 годом.

[Сообщить результат](https://github.com/kaoskinkae/MagicEFIPlus/issues/new) · Укажите версию, сборку macOS, процессор, диск и шаги. Скройте серийные номера и UUID.

[← MagicEFI Plus](README.ru.md) · [ESP Mounter Pro · Micky1979](https://github.com/kaoskinkae/ESP-Mounter-translate) · [MagicEFI · plvxt](https://plvxt.github.io/magicefi/)
