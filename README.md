# MeshArc

<img src="AppScope/resources/base/media/app_icon.png" width="88" alt="MeshArc app icon" align="right">

A native HarmonyOS client for your Tailscale network. Reach your computer or NAS, move files between devices and open a remote media library from a phone, tablet or HarmonyOS PC.

[简体中文](README.zh-CN.md) · [Get started](docs/getting-started.md) · [All guides](docs/README.md) · [Troubleshooting](docs/troubleshooting.md)

[![Latest release](https://img.shields.io/github/v/release/flypigJ/MeshArc?label=Release&logo=github)](https://github.com/flypigJ/MeshArc/releases/latest)
[![AppGallery](https://img.shields.io/badge/AppGallery-Download-2563eb)](https://appgallery.huawei.com/app/detail?id=io.github.tailscaleohos)
[![License: MITNC-1.0](https://img.shields.io/badge/License-MITNC--1.0-blue.svg)](LICENSE)

## Get MeshArc

| What you need | Where to go |
| --- | --- |
| Install on your device | [Huawei AppGallery](https://appgallery.huawei.com/app/detail?id=io.github.tailscaleohos). Check the listing for available versions and supported devices |
| Sign a package yourself | [GitHub release 2.3.0](https://github.com/flypigJ/MeshArc/releases/tag/v2.3.0) provides an **unsigned HAP**, a **ZIP containing the unsigned APP** and [checksums](https://github.com/flypigJ/MeshArc/releases/download/v2.3.0/SHA256SUMS.txt). [Verify the download](docs/getting-started.md#verify-a-github-download) before signing |
| Build the released version | Check out [`v2.3.0`](https://github.com/flypigJ/MeshArc/tree/v2.3.0) and follow the [Windows build guide](docs/development.md). The [app manifest on this branch](AppScope/app.json5) can differ from the release |

The guides below cover **MeshArc 2.3.0** (build `200000022`). [Release notes](docs/releases/2.3.0.md) · [Changelog](CHANGELOG.md) · [Compatibility](STATUS.md)

## Connect for the first time

1. Install [Tailscale](https://tailscale.com/download) on the computer or NAS you want to reach. Sign in to the same private network on both devices.
2. In MeshArc, confirm the default server or enter the Headscale URL from your administrator. Choose **Sign in with browser** or **Use an auth key**.
3. Connect and approve the HarmonyOS VPN request. Open **Devices**, select an online device and copy its Tailscale IP. Enter that address and the service's port in your browser or remote desktop client.

If a name fails, try the IP first. **Use MagicDNS** is on by default for new settings. Name resolution also depends on your network's DNS configuration.

## Find a task

| In MeshArc | What you can do |
| --- | --- |
| **Devices** | Pin a device, check latency, copy an address or open a detected media service in HosPlayer. Pair Sunshine with a compatible MoonlightOH client for streaming |
| **Transfer** | Use Taildrop for files, photos or a text message delivered as a UTF-8 `.txt` file. Send to a compatible LocalSend receiver |
| **Files** | Browse Taildrive shares. Preview, download and upload files according to your permissions |
| **Settings** | Choose an exit node, accept subnet routes, configure per-app VPN, DNS or port forwarding, and protect local access with system authentication |

See the [English feature guide](docs/feature-setup.md) or [中文功能指南](docs/feature-setup.zh-CN.md). Offline help is under **Settings → Help → User guide**. On a HarmonyOS PC, set the close action in **Settings → Background running → When closing the window**.

## Develop and report issues

The [release source](https://github.com/flypigJ/MeshArc/tree/v2.3.0) targets **HarmonyOS API 26.0.0 / arm64** and pins Tailscale **1.104.5** and OpenHarmony Go **1.27.3**. It builds its own 46-export bridge. The [standalone native core](https://github.com/flypigJ/tailscale-ohos-core) exposes 41 symbols. [Compare the interfaces](https://github.com/flypigJ/tailscale-ohos-core/blob/main/docs/integration.md#mesharc-compatibility) before integrating it.

[Windows development](docs/development.md) · [macOS Debug notes](docs/build-macos.md) · [Contribution guide](CONTRIBUTING.md) · [Issues](https://github.com/flypigJ/MeshArc/issues)

Before posting a report, remove sign-in links, keys, account identifiers and private network details. [Troubleshooting](docs/troubleshooting.md) explains how to narrow down a connection problem and save a diagnostic report locally.

## License

Original material solely owned by flypigJ is licensed under [MITNC-1.0](LICENSE). Other contributors’ existing [BSD-3-Clause](LICENSE-BSD-3-Clause) grants remain in effect. Third-party components retain their original licenses and copyright notices. See [third-party notices](THIRD_PARTY_NOTICES.md).

## Credits

- [Tailscale](https://github.com/tailscale/tailscale) for the networking engine.
- [OpenHarmony Go](https://gitcode.com/openharmony-sig/ohos_golang_go) for the Go toolchain port.
- [LocalSend](https://github.com/localsend/localsend) for the local file-sharing protocol and implementation reference.
- Everyone testing MeshArc, reporting issues and contributing improvements.

MeshArc is an independent community project and is not affiliated with or endorsed by Tailscale Inc.
