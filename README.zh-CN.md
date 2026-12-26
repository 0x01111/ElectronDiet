# ElectronDiet

[English](README.md) | [简体中文](README.zh-CN.md)

[![CI](https://github.com/0x01111/ElectronDiet/actions/workflows/ci.yml/badge.svg)](https://github.com/0x01111/ElectronDiet/actions/workflows/ci.yml)
[![Platform](https://img.shields.io/badge/platform-macOS%2012%2B-blue.svg)](#兼容性)
[![License: MIT](https://img.shields.io/badge/License-MIT-green.svg)](LICENSE)

找出切到后台后仍在占用 CPU 的 Electron 应用。菜单栏 `ED` 显示合计 CPU，主窗口按应用归并主进程和 Helper，提供实时 RSS、24 小时累计 CPU 秒排行和每 10 分钟的资源趋势。

全程在本地运行，**无需 sudo、不执行外部命令、不联网、无第三方依赖**。

---

## 快速开始

### 方式一：下载预编译安装包
1. 前往 [GitHub Releases](https://github.com/0x01111/ElectronDiet/releases) 下载对应架构的 `.dmg` 或 `.zip`。
2. 打开 DMG，将 **`ElectronDiet.app`** 拖入 **应用程序（Applications）**。
3. 启动 **`ElectronDiet.app`**。由于采用本地临时签名（未公证），首次打开如遇 Gatekeeper 提示，请右键 **`ElectronDiet.app`** → **打开**。

### 方式二：源码构建并安装
依赖：macOS 12 及以上，安装 macOS SDK 与 Swift 编译器（`xcode-select --install`）。

```sh
git clone https://github.com/0x01111/ElectronDiet.git
cd ElectronDiet
./test.sh
./build.sh
cp -R build/ElectronDiet.app /Applications/
open /Applications/ElectronDiet.app
```

运行 `./package.sh` 可测试、构建并校验当前架构的 DMG、ZIP 和 SHA-256 校验文件（输出到 `build/`）。

---

## 使用说明

1. **等待两次采样**：打开应用后等待两个采样周期再看 CPU。「`—`」表示尚无有效区间。安装或移除软件后点击「重新扫描」，会保留已有历史。
2. **切换后台观察**：正常使用电脑并切换到其他应用。前后两个采样点都不在前台才计入后台。后台同步、会议、音视频播放也会正常消耗 CPU，不能仅凭数值判定为浪费。
3. **查看 24 小时排行**：按累计 **CPU 秒** 排序（例如单核 100% 运行 1 分钟，或 10% 运行 10 分钟，均为 60 CPU 秒）。均值按有效时长加权，历史约每分钟刷新一次。
4. **理解提示标记**：
   - **后台 CPU ≥ 5%**：需累计观察满 5 分钟后台数据。
   - **平均 RSS ≥ 1 GiB**：合并 RSS 可能重复计算共享内存页。
   - 提示仅用于辅助排查（如尝试关闭闲置窗口），程序不会自动暂停或结束任何其他应用。
5. **采样频率与菜单栏操作**：
   - 主窗口打开时每 **5 秒** 采样一次。
   - 最小化、隐藏或关闭窗口后每 **15 秒** 采样一次。
   - 点击菜单栏 **ED** 可重新打开窗口、暂停/恢复采样或退出。

---

## 数据口径与限制

- **CPU 口径**：按匹配的 PID 和启动时间计算 `(Δuser + Δsystem) / Δelapsed`，**100% 表示 1 个逻辑核心满载**。
- **识别范围**：扫描 `/Applications` 和 `~/Applications` 中包含 `Electron Framework.framework` 的应用。框架改名、路径在包外、权限受限、其他安装路径或在两次采样之间结束的进程可能漏计。
- **基线重建**：首次采样、暂停恢复或系统唤醒后需重新建立 CPU 基线，缺失区间不会计入历史。

---

## 隐私与卸载

- 滚动历史数据库位于：`~/Library/Application Support/ElectronDiet/history.sqlite`，仅保存应用路径与汇总指标。
- 应用运行时刷新历史会自动清理超过 24 小时的记录；点击垃圾桶确认后可立即清空。
- 导出的 Markdown 报告不含完整路径，分享前请自行检查应用名称。
- **卸载**：从菜单栏退出 ElectronDiet，删除 `/Applications/ElectronDiet.app`，如需清除历史可一并删除 `~/Library/Application Support/ElectronDiet`。

---

## 兼容性

- 需要 **macOS 12+**。
- 实测环境：Intel Mac、macOS 12.7.6、Swift 5.7.2。
- 采用本地 ad-hoc 签名，未经过 Apple 公证。

## 开源协议

[MIT](LICENSE)
