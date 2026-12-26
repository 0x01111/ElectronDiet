# ElectronDiet

[English](README.md) · macOS 12 及以上 · 本地运行 · 无第三方依赖

哪些 Electron 应用切到后台后还在占 CPU？菜单栏 ED 显示合计 CPU，主窗口按应用归并主进程和 Helper。切换到「24 小时排行」可看累计 CPU 秒、后台均值和每 10 分钟的总量趋势。

## 使用

1. 打开应用，等第二次采样后再看 CPU。「—」表示还没有有效区间。安装或移除软件后点「重新扫描」，保留已有历史。
2. 正常使用电脑，再切换到其他应用。前后两个采样点都不在前台才计入后台。后台同步、会议和播放也会消耗 CPU，不能据此判定浪费。
3. 按累计 CPU 秒找出持续耗时的应用。单核 100% 运行一分钟与 10% 运行十分钟都消耗 60 CPU 秒。均值按有效时长加权。历史约每分钟刷新。
4. 后台累计观察满 5 分钟且均值达到 5%，或平均 RSS 达到 1 GiB 时会提示复测。RSS 包含重复计算的共享页。关闭闲置窗口后可对照实时数据，程序不会自动操作其他应用。
5. 窗口打开每 5 秒采样，最小化、隐藏或关闭后每 15 秒采样。点菜单栏 ED 可重新打开、暂停或退出。

## 数据和限制

扫描 /Applications 和 ~/Applications，通过 Electron Framework.framework 识别。框架改名、路径在包外、权限受限或在两次采样之间结束的进程可能漏计。首次采样、暂停恢复或唤醒后需要重新建立 CPU 基线。

数据库位于 `~/Library/Application Support/ElectronDiet/history.sqlite`，记录应用路径与汇总指标。刷新历史时清理超过 24 小时的记录，退出后不会自动清理。点垃圾桶确认后可清空。Markdown 不含完整路径，分享前请检查应用名称。

## 本地构建

安装带 macOS SDK 和 Swift 的开发工具后，在项目目录执行下列命令。

```sh
./test.sh
./build.sh
open build/ElectronDiet.app
```

运行 `./package.sh` 可测试、构建并校验本机架构的 DMG 和 ZIP。采用本地临时签名，未经过 Apple 公证。实测环境为 Intel Mac、macOS 12.7.6 和 Swift 5.7.2。
