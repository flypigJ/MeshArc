# Install and connect MeshArc

[简体中文](getting-started.zh-CN.md) · [Overview](../README.md) · [Feature guide](feature-setup.md) · [中文功能指南](feature-setup.zh-CN.md) · [Troubleshooting](troubleshooting.md)

These steps cover [MeshArc 2.3.0](https://github.com/flypigJ/MeshArc/releases/tag/v2.3.0), build `200000022`. If MeshArc is already installed, [start with sign-in](#sign-in).

## Install

For a regular installation, open [MeshArc in Huawei AppGallery](https://appgallery.huawei.com/app/detail?id=io.github.tailscaleohos) on your device. The store listing shows which version your device can install. The GitHub release and AppGallery have separate distribution schedules.

The GitHub packages target **arm64 / HarmonyOS API 26.0.0**. Both are **unsigned**. Developers need a compatible certificate and profile before installing a HAP. The APP is a distribution container. For a local Debug build see [Development](development.md).

| Download | Contents and use |
| --- | --- |
| [Unsigned HAP](https://github.com/flypigJ/MeshArc/releases/download/v2.3.0/MeshArc-2.3.0-200000022-arm64-unsigned.hap) | Application module for a developer who can sign it |
| [Unsigned APP in a ZIP](https://github.com/flypigJ/MeshArc/releases/download/v2.3.0/MeshArc-2.3.0-200000022-arm64-unsigned.app.zip) | Unpack once to obtain the `.app` and its `.app.sha256` file. The APP contains the HAP |
| [SHA256SUMS.txt](https://github.com/flypigJ/MeshArc/releases/download/v2.3.0/SHA256SUMS.txt) | Expected SHA-256 values for the downloadable HAP and ZIP |

A different signing identity can prevent an in-place update. If an update is rejected, check the package and signing identity before doing anything else. Uninstalling can erase local account state and received files.

### Verify a GitHub download

Save the desired package and `SHA256SUMS.txt` from the same release into one folder. Open PowerShell there. Run the hash command for the file you downloaded and compare the full value with the row for that exact filename.

```powershell
Get-Content -LiteralPath .\SHA256SUMS.txt
Get-FileHash -Algorithm SHA256 -LiteralPath .\MeshArc-2.3.0-200000022-arm64-unsigned.hap
```

For the APP, verify the ZIP first. Extract it into an empty folder, then compare the APP hash with the extracted checksum.

```powershell
Get-FileHash -Algorithm SHA256 -LiteralPath .\MeshArc-2.3.0-200000022-arm64-unsigned.app.zip
```

After the ZIP matches, run these commands in the same download directory.

```powershell
Expand-Archive -LiteralPath .\MeshArc-2.3.0-200000022-arm64-unsigned.app.zip -DestinationPath .\MeshArc-230
Get-Content -LiteralPath .\MeshArc-230\MeshArc-2.3.0-200000022-arm64-unsigned.app.sha256
Get-FileHash -Algorithm SHA256 -LiteralPath .\MeshArc-230\MeshArc-2.3.0-200000022-arm64-unsigned.app
```

Stop if a hash differs. A matching hash checks the downloaded bytes. Signing remains a separate step.

## Sign in

1. Install [Tailscale](https://tailscale.com/download) on the computer, NAS or server you want to reach. Confirm which private network (tailnet) to join.
2. On **Connect your devices**, choose **Confirm and continue** to use the default Tailscale server. For Headscale, tap the server row, enter the URL from your administrator and choose **Confirm server**. Select the correct account if prompted.
3. Choose **Sign in with browser**, finish authorization in the system browser and return to MeshArc. With a device auth key, choose **Use an auth key** and verify the server before submitting. An API token or OAuth client secret cannot enroll a device.
4. If the network requires device approval, wait for your administrator. If a one-time key times out, check the account and device list before resubmitting.

Use the server and credentials for the same network. Availability of services such as Taildrop and Taildrive depends on the control server and the network's policy. Keep sign-in links and keys private.

## Check the connection

1. Disconnect any other system VPN. In MeshArc, connect and allow the HarmonyOS VPN request.
2. In **Devices**, select an online computer and copy its Tailscale IP.
3. Open a service you know is running. For a NAS web interface, keep the same HTTP or HTTPS scheme and port you normally use, and enter the NAS's Tailscale address. Use a remote desktop client for a desktop service.
4. Once the IP works, try the device's [MagicDNS name](https://tailscale.com/kb/1081/magicdns). **Use MagicDNS** is enabled by default for new settings. A successful ping alone cannot verify that your service accepts connections.

After a device restart, open MeshArc and reconnect manually. On a HarmonyOS PC, choose **Minimize** to restore the window later from the Dock. Change a remembered choice in **Settings → Background running → When closing the window**.

## Next steps

- Open **Settings → Help → User guide** for offline help.
- Follow the [feature guide](feature-setup.md) for per-app VPN, port forwarding, file transfers, remote folders, exit nodes and streaming.
- If sign-in stalls or a service fails to open, use the [troubleshooting guide](troubleshooting.md) before clearing any data.
