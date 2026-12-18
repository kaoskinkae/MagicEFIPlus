[🇬🇧 English](COMPARISON.md) · [🇪🇸 Español](COMPARISON.es.md) · [🇵🇹 Português](COMPARISON.pt.md) · [🇫🇷 Français](COMPARISON.fr.md) · [🇮🇹 Italiano](COMPARISON.it.md) · [🇩🇪 Deutsch](COMPARISON.de.md) · [🇷🇺 Русский](COMPARISON.ru.md) · **🇨🇳 简体中文**

# EFI 挂载工具对比

使用 OpenCore 和多个磁盘时，怎样才能轻松在访达中打开隐藏的 EFI 系统分区（ESP）？我是 MagicEFI Plus 的维护者，以下评分是我根据公开操作说明作出的评价。

**MagicEFI Plus** 和 **MacEFIMounter** 在菜单栏中列出磁盘。Plus 挂载后可显示配置中的 SMBIOS，卸载时需要右键单击。在 **Hackintool** 中打开 **Disks**，在 **OpenCore Configurator** 中选择 **Mount EFI**，无需更改配置。

> **✓ MagicEFI Plus 0.8.15** · kaoskinkae 在 Intel 和 Tahoe 26.7.4 上实测  
> 成功挂载和卸载内置磁盘与 USB 磁盘的 EFI 分区.

> **Tahoe · USB · [Finder](https://www.insanelymac.com/forum/topic/363532-magicefi-plus-086-%E2%80%93-efi-partitions-in-the-macos-menu-bar/?comment=2857643&do=findComment)**  
> 尝试弹出整个 USB 设备时，访达提示 **Preboot** 可能正在使用中。MagicEFI Plus 仅卸载了 EFI 分区，没有出现此提示。其他宗卷仍处于连接状态。拔出设备前，请关闭文件并在访达中弹出整个设备。

## 评分 / 10

易用性（4）+ 访问便利性（3）+ 专注度（3）。直接操作 4 分，单独操作 3 分，脚本 2 分。菜单栏 3 分，打开应用或面板 2 分。专用工具 3 分，磁盘面板 2 分，配置编辑器 1 分。只对额外步骤扣分。语言和可选功能不计分。

访问便利性衡量操作步骤。暂无可比的启动时间。请在同一台 Mac 上连接相同磁盘，每次退出应用后重新启动，测量到可以选择磁盘为止的时间。重复五次，记录中位数，挂载和认证时间另计。 查阅的 MagicEFI 2.1.0 代码为启动画面设定了 10 秒延迟。此数值来自代码，未经计时。 强制等待时，访问便利性最高为 1 分。在 Tahoe 上出现故障的版本暂不评分。

| 工具与作者 | 入口 | 评分 / 10 |
| --- | --- | ---: |
| MacEFIMounter | 菜单栏 | **10** (4+3+3) |
| ESP Mounter Pro Tahoe 3.0.2 | 菜单栏 | **10** (4+3+3) |
| MagicEFI Plus 0.8.15 | 紧凑菜单 | **10** (4+3+3) |
| ESP Mounter | 菜单或窗口 | **10** (4+3+3) |
| Un-MountEFI | 独立操作 | **9** (3+3+3) |
| EFI-Mounter 1.2.0 | 磁盘列表 | **9** (4+2+3) |
| MagicEFI 2.1.0 | 单按钮 | **8** (4+1+3) |
| MountEFI · chris1111 | 专用应用 | **8** (3+2+3) |
| MountEFI · CorpNewt | 终端或磁盘 ID | **7** (2+2+3) |
| Hackintool 5.0.15 | Disks 标签页 | **7** (3+2+2) |
| PartEFIMount | Bash 脚本 | **7** (2+2+3) |
| Clover Configurator 5.30.0.0 | Mount EFI 面板 | **6** (3+2+1) |
| OpenCore Configurator 2.79.0.0 | Mount EFI 面板 | **6** (3+2+1) |
| OCAuxiliaryTools | 挂载并打开 plist | **6** (3+2+1) |
| ESP Mounter Pro 1.9.1 ⚠ | 弹出菜单 | — |
| EFI Mounter / v3 | 历史记录 | — |

## macOS · Tahoe

原版 ESP Mounter Pro 在我的 Tahoe 设备上无法正常工作。StefanAlMare 报告其 [1.9.1 补丁](https://www.insanelymac.com/forum/topic/363094-esp-mounter-pro-tahoe/?comment=2856333&do=findComment) 在 Intel 和 Tahoe 26.6.1 上可用。

R = 仓库创建日期 · P = 公开记录，可能晚于开发日期 · * = 所查版本的最低要求 · A = 作者提及 Tahoe · ? = 未验证 · — = 数据不足。最低要求不能保证兼容 Tahoe。

| 工具与作者 | 最早记录 | macOS | Tahoe |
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

¹ 论坛分享者。v3 的帖子发表于 2016 年。

[提交测试结果](https://github.com/kaoskinkae/MagicEFIPlus/issues/new) · 请注明应用版本、macOS 构建号、处理器、磁盘类型及步骤。请隐藏序列号和 UUID。

[← MagicEFI Plus](README.zh-Hans.md) · [ESP Mounter Pro · Micky1979](https://github.com/kaoskinkae/ESP-Mounter-translate) · [MagicEFI · plvxt](https://plvxt.github.io/magicefi/)
