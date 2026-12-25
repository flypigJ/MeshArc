# Getting started with MeshArc

[Project overview](../README.md)

## Install

### AppGallery

[Get MeshArc on Huawei AppGallery](https://appgallery.huawei.com/app/detail?id=io.github.tailscaleohos). Check the listing for device eligibility and system requirements.

### GitHub Releases

[MeshArc 2.3.0 on GitHub](https://github.com/flypigJ/MeshArc/releases/tag/v2.3.0) provides an **unsigned HAP**, an **unsigned APP** and SHA-256 checksums for **arm64 / API 26.0.0**. Verify the checksum before signing. The APP contains the HAP. To install a HAP on a device, sign it with a compatible certificate and profile. A different signing identity can prevent an in-place upgrade. For the regular installation path, use AppGallery.

For local builds and device installation, use the [Windows development guide](development.md) or [macOS build guide](build-macos.md).

## Join your tailnet

1. Install and configure [Tailscale](https://tailscale.com/download) on the computers, NAS devices or servers you want to access.
2. Confirm the Tailscale server or enter your administrator’s Headscale URL. Choose the account, then **Sign in with browser** and return after authorization. If you were given a device key, choose **Use an auth key**.
3. Connect, approve the HarmonyOS VPN prompt, and wait for the connection to become ready.
4. Select a device to access a service, send files, or browse an existing Taildrive share.

With **Use MagicDNS** enabled and names configured in your tailnet, you can connect by name. If a name fails, try the Tailscale IP. Disconnect other system VPNs before connecting. After a device restart, open MeshArc and reconnect manually.

Use a device auth key for the selected server. Keep it out of screenshots, diagnostics and support requests. If you use a single-use key, check device approval before trying again.

## Feature setup

Open **Settings → Help → User guide** for offline instructions. See the [English setup guide](feature-setup.md) or [中文使用指南](feature-setup.zh-CN.md) for remote desktop, NAS, Taildrop and Taildrive examples.

## Devices and connections

- In **Devices**, long-press a device and choose **Pin** to keep it near the top of its group. While connected, choose **Ping** on an online device for a new latency measurement. Offline devices do not receive background pings.
- To set up per-app routing, disconnect first. Open **Settings → Network & connection → Per-app VPN**. Choose **Only listed apps** or **Exclude listed apps**, enter one bundle name per line and save. Use **Default** to clear this account's list. MeshArc reapplies its own list on reconnect and cannot import a list from system settings.
- On a HarmonyOS PC, closing a window can minimize MeshArc or exit it. Change a remembered choice in **Settings → Background running → When closing the window**.

## Files, routes and media

- **Exit nodes and subnet routes:** configure the remote node and approve routes in your tailnet before using them in MeshArc.
- **Taildrop:** the receiving device must support file reception and be eligible under your tailnet's settings. For text, open **Transfer**, find the receiver and choose **Text** in its row, type your message and tap **Send**. The receiver gets a UTF-8 `.txt` file. If preparation fails, retry with the draft still in the editor.
- **Taildrive:** configure the remote share and its access permissions first. Available file operations depend on those permissions.
- **Media:** Jellyfin, Emby or Plex must be running and reachable. MeshArc can pass server details to HosPlayer; sign in to your media account inside the player.
- **App and folder locks:** system authentication protects access through MeshArc on this device. Remote access remains governed by your tailnet and share permissions.

MeshArc does not expose remote services or change your tailnet access policy for you.

## Troubleshooting

If startup times out, check the network and control-server address and use **Retry initialization**. If your administrator must approve the device, wait for approval before reconnecting.

For an intermittent relay or high latency, open **Settings → About & help → Diagnostics and fault reports → Direct path diagnostics**. Start a three-minute capture, reproduce the issue, select the affected device and choose **Test path**. Automatic mode tests up to three devices. Wait 30 seconds between probes. A result describes that measurement only. Network and NAT conditions determine whether a direct path is possible.

Choose **Stop and share report** or stop the capture and use **Save ZIP to Files**. Review the report before sharing it. Keep auth keys, authorization links and private network details out of public issues.

Check that both devices are online in the same tailnet, the remote service is running, and your access policy permits the connection. Screen-off, network-transition and long-session reliability remain areas of active testing.

For persistent problems, search [existing issues](https://github.com/flypigJ/MeshArc/issues), then follow the [reporting guide](../CONTRIBUTING.md#report-a-problem). Include your MeshArc version, device model, HarmonyOS version and reproduction steps.
