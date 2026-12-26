# MeshArc

<img src="AppScope/resources/base/media/app_icon.png" width="96" alt="MeshArc app icon">

A native Tailscale community client for HarmonyOS NEXT.

[![Latest release](https://img.shields.io/github/v/release/flypigJ/MeshArc?label=Release&logo=github)](https://github.com/flypigJ/MeshArc/releases/latest)
[![AppGallery](https://img.shields.io/badge/AppGallery-Download-2563eb)](https://appgallery.huawei.com/app/detail?id=io.github.tailscaleohos)
[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-blue.svg)](LICENSE)

Connect your HarmonyOS device to your tailnet. Reach your computers and NAS, move files between devices, and open your remote media library.

## What's new in 2.3.0

[Read the changelog](CHANGELOG.md)

- Confirm your server and sign in with a browser or device auth key. Retry a stalled startup without clearing app data.
- Pin devices, refresh latency on demand and capture a path report for one device.
- Send text from **Transfer** and keep the draft if preparation fails.
- Set per-app VPN coverage for each account. On a HarmonyOS PC, choose what happens when you close the window.

The [GitHub packages](https://github.com/flypigJ/MeshArc/releases/latest) are **unsigned**. Use AppGallery for store installation. See [Getting started](docs/getting-started.md) for signing and compatibility.

## Features

1. **Private networking:** connect to Tailscale, inspect device status and latency, and access services by Tailscale IP.
2. **Exit nodes and subnet routes:** use an available exit node, accept approved routes, and control local network access.
3. **File sharing:** send and receive files with Taildrop through MeshSend; browse, upload and download authorized Taildrive shares.
4. **Media integration:** discover Jellyfin, Emby and Plex servers and open them in HosPlayer.
5. **Local privacy:** protect app access and Taildrive folders with system authentication.
6. **Native experience:** adaptive ArkUI layouts, light and dark themes, and English and Chinese app interfaces.

## Compatibility

The 2.3.0 source and GitHub packages require **HarmonyOS API 26.0.0** and **arm64**. MeshArc adapts to phones, tablets and 2-in-1 PCs. Check AppGallery for the requirements of the store version.

The [engine lock](native/engine-lock.json) pins **Tailscale 1.104.5** and **OpenHarmony Go 1.27.3**.

- **Use MagicDNS** is on by default for new settings. If the tailnet does not provide a name, connect by Tailscale IP.
- Reconnect manually after restarting your device.
- Disconnect other system VPNs before connecting.

## Usage

- [Get MeshArc on AppGallery](https://appgallery.huawei.com/app/detail?id=io.github.tailscaleohos)
- [Download unsigned HAP and APP packages and checksums](https://github.com/flypigJ/MeshArc/releases/latest)
- [Installation and first connection](docs/getting-started.md)
- [Feature setup: Taildrop, Taildrive, routes and more](docs/feature-setup.md) · [中文开启指南](docs/feature-setup.zh-CN.md)
- [Build on Windows](docs/development.md) · [Build on macOS](docs/build-macos.md)

## Contributing

Bug reports, documentation, device testing and focused pull requests are welcome. Read the [contributing guide](CONTRIBUTING.md) and search [existing issues](https://github.com/flypigJ/MeshArc/issues) before opening a report.

## License

Original material solely owned by flypigJ is licensed under [MITNC-1.0](LICENSE). Other contributors’ existing [BSD-3-Clause](LICENSE-BSD-3-Clause) grants remain in effect. Third-party components retain their original licenses and copyright notices; see [third-party notices](THIRD_PARTY_NOTICES.md).

## Credits

- [Tailscale](https://github.com/tailscale/tailscale) for the networking engine.
- [OpenHarmony Go](https://gitcode.com/openharmony-sig/ohos_golang_go) for the Go toolchain port.
- [LocalSend](https://github.com/localsend/localsend) for the local file-sharing protocol and implementation reference.
- Everyone testing MeshArc, reporting issues and contributing improvements.

MeshArc is an independent community project and is not affiliated with or endorsed by Tailscale Inc.
