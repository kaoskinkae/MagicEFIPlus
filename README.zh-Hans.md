![MagicEFI Plus](Screenshots/Header.png)

[🇬🇧 English](README.md) · [🇪🇸 Español](README.es.md) · [🇫🇷 Français](README.fr.md) · [🇩🇪 Deutsch](README.de.md) · [🇮🇹 Italiano](README.it.md) · [🇵🇹 Português](README.pt.md) · [🇷🇺 Русский](README.ru.md) · **🇨🇳 简体中文**

# MagicEFI Plus 0.8.20

从 macOS 菜单栏管理内置磁盘和 USB 设备上的 EFI 分区。

[![下载通用版应用](Screenshots/Download-zh-Hans.svg)](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.20/MagicEFIPlus-0.8.20-build36-Universal.zip)

[Xcode](https://github.com/kaoskinkae/MagicEFIPlus/releases/download/v0.8.20/MagicEFIPlus-0.8.20-Source.zip) · [更新日志](CHANGELOG.md) · [报告问题](https://github.com/kaoskinkae/MagicEFIPlus/issues/new) · [InsanelyMac](https://www.insanelymac.com/forum/topic/363532-magicefi-plus-086-%E2%80%93-efi-partitions-in-the-macos-menu-bar/)

**[EFI 挂载工具对比 →](COMPARISON.zh-Hans.md)**

<a href="https://developer.apple.com/xcode/swiftui/"><img src="https://developer.apple.com/assets/elements/icons/swiftui/swiftui-96x96_2x.png" width="24" height="24" align="middle" alt="SwiftUI"> <strong>使用 SwiftUI 构建</strong></a> · macOS 13.5+ · Intel / Apple Silicon

![OpenCore · iMac19,1 · iMac17,1](Screenshots/SMBIOS.png)

## 快速入门

退出旧版本，解压 ZIP 并将应用移至“应用程序”文件夹。启动后点击菜单栏中的蝠鲼图标。设置中可选择八种语言、启用 Glass 效果并显示磁盘详情。关闭菜单十秒后再次打开，会回到磁盘列表。

在 macOS 13.5 及以上版本的菜单栏中管理 EFI 分区。通用版包含 Intel 和 Apple Silicon 两种架构，主要面向黑苹果和 Intel Mac。Apple Silicon 上的外置 EFI 检测仍需测试。应用采用临时签名，未经 Apple 公证。

## 更新

应用在启动时及每隔 15 分钟检查更新并显示版本说明。选择“立即更新”以验证更新，在 EFI 操作完成后自动安装并重新启动应用，或选择“稍后”推迟安装。

<details>
<summary>识别各个 EFI 分区的机型</summary>

挂载 EFI 后即可查看该分区 EFI/OC/config.plist 中配置的机型。图中的 SanDisk 和 USB 闪存盘都使用 OpenCore 1.0.8，但机型分别为 iMac19,1 和 iMac17,1。应用不会修改文件，也不会显示序列号。缺少有效机型时只显示引导程序。重新挂载可刷新缓存。

右键点击磁盘可选择只读挂载、添加收藏、更换图标或将 ZIP 备份保存到 EFI 分区之外。备份可能包含设备标识符，请妥善保管。红色 ⏏ 命令仅卸载 EFI 分区，拔出设备前请另行弹出整个设备。

USB 标签表示连接方式。自动模式可识别 macOS、Windows（包括 UFSD_NTFS）和 Linux。蓝旗表示匹配到的启动路径。检测到已识别的 OpenCore 或 Clover 版本有更新时会显示橙点。应用不会安装引导程序。

| 磁盘 | 设置与致谢 |
| --- | --- |
| ![磁盘](Screenshots/Drives.png) | ![设置与致谢](Screenshots/Settings.png) |

[磁盘图标一览](Icons/README.md)

</details>

<details>
<summary>构建与测试</summary>

解压项目，用 Xcode 26 打开 MagicEFIPlus.xcodeproj，或在项目目录中执行以下命令。

```sh
bash build.sh
bash Tests/ReleaseChecks.sh
build/Build/Products/Release/MagicEFIPlus.app/Contents/MacOS/MagicEFIPlus --test-windows
```

</details>

## 贡献者 · 3

| | 贡献者 | MagicEFI Plus |
|:---:|:---|:---|
| <a href="https://github.com/kaoskinkae"><img src="https://github.com/kaoskinkae.png?size=96" width="44" height="44" alt=""></a> | **[kaoskinkae](https://github.com/kaoskinkae)** | 创意、设计和真机测试 |
| <a href="https://github.com/kgp-macPro"><img src="https://github.com/kgp-macPro.png?size=96" width="44" height="44" alt=""></a> | **[KGP](https://github.com/kgp-macPro)** | 磁盘图标设计 |
| <a href="https://openai.com/codex/"><img src="https://github.com/openai.png?size=96" width="44" height="44" alt="OpenAI"></a> | **[OpenAI Codex](https://openai.com/codex/)** | 辅助 SwiftUI 开发、调试和自动化测试 |

## 创意来源

[**plvxt**](https://plvxt.github.io/magicefi/) 开发了 MagicEFI，为本独立实现提供了灵感。

代码 · [MIT](LICENSE)

KGP 图标仅供非商业使用 · [CC BY-NC 4.0](https://creativecommons.org/licenses/by-nc/4.0/) · [Credits.txt](Credits.txt)
