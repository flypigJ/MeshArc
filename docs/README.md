# MeshArc documentation · 文档目录

[Project home](../README.md) · [中文首页](../README.zh-CN.md) · [GitHub Release](https://github.com/flypigJ/MeshArc/releases/tag/v2.3.0)

These guides cover **2.3.0 / 200000022**. For matching source, use [`v2.3.0`](https://github.com/flypigJ/MeshArc/tree/v2.3.0). For the version of this branch, see [AppScope/app.json5](../AppScope/app.json5).

以下使用指南对应 **2.3.0**。复现发布版请选用上方标签。应用市场版本以商店页面为准。

## Use MeshArc · 使用应用

| Task | English | 简体中文 |
| --- | --- | --- |
| Install, verify packages and join a network | [First connection](getting-started.md) | [安装、校验与登录](getting-started.zh-CN.md) |
| Reach a NAS, transfer files and configure routing | [Feature guide](feature-setup.md) | [功能开启指南](feature-setup.zh-CN.md) |
| Check DNS, relay paths, app coverage and reports | [Troubleshooting](troubleshooting.md) | [排障与诊断](troubleshooting.zh-CN.md) |
| Check the version and device scope | [Compatibility and test scope](../STATUS.md) | [本版更新日志](releases/2.3.0.md) |

Offline help is in **Settings → Help → User guide**. 离线帮助在「设置 → 帮助 → 使用指南」。

## Build and contribute · 开发与贡献

- [Windows development](development.md) covers the engine lock, toolchain, Debug checks and release packaging. [macOS](build-macos.md) covers the default Debug entry.
- [Design and device review](harmonyos-ui-design-system.md) documents the app's navigation, window behavior and sign-in states in Chinese.
- [HosPlayer integration](hosplayer-integration-prototype.md) describes the server import handoff and offline checks.
- [Contribution checklist](../CONTRIBUTING.md) covers issue reports, privacy and relevant tests. See [licensing](../LICENSE), [other contributors' terms](../LICENSE-BSD-3-Clause) and [third-party notices](../THIRD_PARTY_NOTICES.md).
- [Standalone core](https://github.com/flypigJ/tailscale-ohos-core) · [独立内核构建与接入](https://github.com/flypigJ/tailscale-ohos-core/blob/main/docs/quickstart.zh-CN.md). The application calls five additional symbols. Use the application build for MeshArc.

## Earlier records · 历史资料

These documents preserve observations from the revisions they describe. Use the guides above for installation and build commands.

- [Changelog](../CHANGELOG.md) and [1.1.0 release notes](releases/1.1.0.md)
- [Taildrop implementation plan](taildrop-technical-plan.md)
- [Background VPN investigation](background-vpn-reliability.md) and [network recovery investigation](vpn-network-recovery.md)
- [2026 年 9 月的内核升级评估](tailscale-core-upgrade-assessment.md)
