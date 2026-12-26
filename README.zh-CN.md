# MeshArc

<img src="AppScope/resources/base/media/app_icon.png" width="88" alt="MeshArc 应用图标" align="right">

MeshArc 是面向鸿蒙手机、平板和电脑的 Tailscale 社区客户端。连接你的专用网络后，可以远程访问电脑和 NAS、在设备间传文件，或打开家里的媒体库。

[English](README.md) · [首次连接](docs/getting-started.zh-CN.md) · [文档目录](docs/README.md) · [常见问题](docs/troubleshooting.zh-CN.md)

[![GitHub 发布版](https://img.shields.io/github/v/release/flypigJ/MeshArc?label=Release&logo=github)](https://github.com/flypigJ/MeshArc/releases/latest)
[![AppGallery](https://img.shields.io/badge/AppGallery-Download-2563eb)](https://appgallery.huawei.com/app/detail?id=io.github.tailscaleohos)
[![授权许可 MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-blue.svg)](LICENSE)

## 下载与安装

| 你的需求 | 获取方式 |
| --- | --- |
| 直接在设备上安装 | 前往[华为应用市场](https://appgallery.huawei.com/app/detail?id=io.github.tailscaleohos)，以商店显示的版本和设备支持情况为准 |
| 自行签名 | [GitHub 2.3.0 发布页](https://github.com/flypigJ/MeshArc/releases/tag/v2.3.0)提供**未签名 HAP**、**内含未签名 APP 的 ZIP** 和[校验文件](https://github.com/flypigJ/MeshArc/releases/download/v2.3.0/SHA256SUMS.txt)。请先[核对下载文件](docs/getting-started.zh-CN.md#校验-github-下载文件)，签名后再安装 |
| 从源码编译发布版 | 选择 [`v2.3.0` 标签](https://github.com/flypigJ/MeshArc/tree/v2.3.0)，按 [Windows 构建说明](docs/development.md)操作。[当前分支的应用版本](AppScope/app.json5)可能与发布版不同 |

以下使用说明对应 **MeshArc 2.3.0**（`200000022`）。[本版更新日志](docs/releases/2.3.0.md) · [历史记录](CHANGELOG.md) · [兼容性与验证范围](STATUS.md)

## 第一次连接

1. 在要访问的电脑或 NAS 上安装 [Tailscale](https://tailscale.com/download)，登录你准备在 MeshArc 中使用的专用网络。
2. 打开 MeshArc，确认默认服务器，或填写管理员提供的 Headscale 地址。选择「使用浏览器登录」或「使用设备密钥登录」。
3. 连接并允许系统 VPN 请求。在「设备」中选一台在线设备，复制它的 Tailscale IP，在浏览器或远程桌面客户端中填入地址和服务端口。

新配置默认开启「使用 MagicDNS」。如果设备名打不开，先试 IP，再检查所在网络的 DNS 配置。

## 从哪里开始

| 页面 | 可以做什么 |
| --- | --- |
| 设备 | 置顶、测延迟、复制地址。用 HosPlayer 打开已识别的媒体库，或用支持联动的 MoonlightOH 连接已配对的 Sunshine 主机 |
| 传输 | 通过 Taildrop 发送文件、照片和文字。对端会以 UTF-8 编码的 `.txt` 文件收到文字。也可向兼容 LocalSend 的接收端发送文件 |
| 文件 | 浏览 Taildrive 共享目录，按权限预览、下载或上传文件 |
| 设置 | 选择出口节点，接受子网路由，设置分应用 VPN、DNS、端口映射和本机访问保护 |

查看[中文功能指南](docs/feature-setup.zh-CN.md)或 [English guide](docs/feature-setup.md)。离线时可打开「设置 → 帮助 → 使用指南」。在鸿蒙电脑上，可在「设置 → 后台运行 → 关闭窗口时」选择最小化、退出或每次询问。

## 开发与反馈

[2.3.0 源码](https://github.com/flypigJ/MeshArc/tree/v2.3.0)面向 **HarmonyOS API 26.0.0 / arm64**，使用 Tailscale **1.104.5** 和 OpenHarmony Go **1.27.3**。应用自带的桥接层导出 46 个 C 接口，[独立内核仓库](https://github.com/flypigJ/tailscale-ohos-core/blob/main/README.zh-CN.md)提供 41 个。编译应用时请使用应用自己的依赖，详见[接口差异](https://github.com/flypigJ/tailscale-ohos-core/blob/main/docs/quickstart.zh-CN.md#与-mesharc-的区别)。

[Windows 开发](docs/development.md) · [macOS Debug 说明](docs/build-macos.md) · [贡献指南](CONTRIBUTING.md) · [反馈问题](https://github.com/flypigJ/MeshArc/issues)

遇到问题可先看[排障步骤和报告导出方法](docs/troubleshooting.zh-CN.md)。公开反馈前请移除授权链接、密钥、账号标识和私人网络信息。

## 许可与致谢

flypigJ（flypigJ）独立拥有的原创部分采用 [MITNC-1.0](LICENSE)。其他贡献者已有的 [BSD-3-Clause](LICENSE-BSD-3-Clause) 授权继续有效。第三方组件保留各自的[许可与版权声明](THIRD_PARTY_NOTICES.md)。

感谢 [Tailscale](https://github.com/tailscale/tailscale) 网络引擎、[OpenHarmony Go](https://gitcode.com/openharmony-sig/ohos_golang_go) 移植项目、[LocalSend](https://github.com/localsend/localsend) 协议与实现，以及参与测试、反馈和开发的所有贡献者。MeshArc 由社区独立维护，与 Tailscale Inc. 无隶属关系，也未获得其官方背书。
