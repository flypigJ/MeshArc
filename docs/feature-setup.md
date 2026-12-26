# MeshArc feature setup guide

[简体中文](feature-setup.zh-CN.md) · [Install and sign in](getting-started.md) · [Troubleshooting](troubleshooting.md)

In MeshArc 2.3.0, open **Settings → Help → User guide** for offline help. The commands below run on the remote computer. Check the account, addresses and access scope before using an example.

## Connect & access devices

1. [Sign in](getting-started.md#sign-in) to the same network on both devices. On Headscale, confirm the server URL with your administrator.
2. Connect and allow the HarmonyOS VPN request. Open **Devices** and choose an online computer. Copy its Tailscale IP and try the service you plan to use.
3. Long-press a device to **Pin** it within its group. While connected, long-press an online device and choose **Ping** for a fresh latency measurement. For repeated relay use or high latency, [test the path to that device](troubleshooting.md#test-a-device-path).

### DNS and per-app VPN

Disconnect before editing **Settings → Network & connection**. Reconnect to apply the saved settings.

- **Use MagicDNS** is on by default for new settings. If a name fails, try the Tailscale IP and check the tailnet's [DNS configuration](https://tailscale.com/kb/1081/magicdns).
- For **Custom DNS**, enter a reachable IPv4 or IPv6 resolver address. Optionally add a second resolver and up to eight comma-separated search domains. Choose **Save DNS settings**. Leave MagicDNS on to retain device-name resolution.
- Under **Per-app VPN**, choose **Only listed apps** (up to 256) or **Exclude listed apps** (up to 255). Enter one bundle name per line, such as `com.example.app`, and choose **Save app coverage**. Omit MeshArc itself. The app stores lists locally per server and account. It cannot import lists from system settings. Saving **Default** clears this account's MeshArc list.

### Port forwarding

1. Open **Settings → Port forwarding → Add rule**. Choose **Direct TCP/UDP** for a service on an authorized peer. Match the service's protocol, host and port.
2. Choose an unused local port from 1024 to 65535. Leave **Allow LAN access** off for local use. Turning it on exposes the listener on all IPv4 interfaces.
3. Enable the rule, connect the VPN and test from the local client. For example, map local TCP port `8080` to an HTTP service on your NAS at port `80`, then open `http://127.0.0.1:8080`. Disable the rule when finished.

The **SSH -L tunnel** option uses an SSH server for forwarding. Only enter credentials for a server you trust. If MeshArc reports a host-key change, check the new identity with the server administrator before proceeding.

### HarmonyOS PC windows

When closing a window, choose **Minimize** to keep it available in the Dock or **Exit app** to quit. If you selected **Remember my choice**, change it in **Settings → Background running → When closing the window**.

## What can I do once connected?

Open **Devices**, choose an online device and copy its Tailscale IP. MeshArc connects the devices. Use the app that speaks the service's protocol to open the service.

| Goal | On the other device | In HarmonyOS |
| --- | --- | --- |
| Control a desktop | Enable a remote desktop service and authorize your account. For streaming, start Sunshine. | Enter the computer's Tailscale IP in a compatible client. For Sunshine, pair MoonlightOH with the computer, then start streaming from device details. |
| Open a NAS | Find its web service address and port. Check that the service accepts connections from your private network. | In a browser, use the NAS name or address with the correct protocol and port. If the NAS has no Tailscale client, use an approved subnet route to its LAN address. |
| Send a document | Sign in to a receiving device eligible for Taildrop. | Open **Transfer**, select the device and send a small file. Check the received file on the other device. |
| Browse a folder | Publish and authorize a Taildrive share. | Open **Files** and select the computer and share. Check read access before trying an upload. |

If a device is online but its service does not open, check that the service is running, listening on the expected port and reachable under your access policy. If the IP works but the name fails, check MagicDNS.

## Taildrop · send & receive files

1. Ask your administrator to enable **Send Files** in the Tailscale admin console’s general settings.
2. Sign in with the same personal account on both devices.
3. Select a device in Transfer to send files or photos, and save received items to Files or Photos.

Use personal devices you own. Tagged nodes and devices shared by another user are ineligible. For the macOS Share menu, enable Tailscale in **System Settings → General → Login Items & Extensions → Sharing**.

For plain text, choose **Text** on the receiver’s row in **Transfer**, enter the message and tap **Send**. Taildrop delivers a UTF-8 `.txt` file. If preparation fails, the draft stays open so you can retry.

[Reference](https://tailscale.com/kb/1106/taildrop)

## Taildrive · remote folders

1. In Access controls, grant your account drive:share, drive:access, and tailscale.com/cap/drive.
2. Share a local folder from a computer running Tailscale 1.64+.
3. Open Files in MeshArc and browse by device → share.

If you need to upload or edit, ask the administrator to check write access to that specific share.

Replace `you@example.com` and `docs` with the intended identity and share. Have an administrator merge the required entries into the existing policy. This example grants read access to one share on the user’s own devices. Existing grants can also provide access.

```json
{
  "nodeAttrs": [
    {
      "target": [
        "you@example.com"
      ],
      "attr": [
        "drive:share",
        "drive:access"
      ]
    }
  ],
  "grants": [
    {
      "src": [
        "you@example.com"
      ],
      "dst": [
        "autogroup:self"
      ],
      "app": {
        "tailscale.com/cap/drive": [
          {
            "shares": [
              "docs"
            ],
            "access": "ro"
          }
        ]
      }
    }
  ]
}
```

Create or choose a folder on the sharing computer first. Replace the example path with the path to that folder. Use only the block for your system.

Windows PowerShell

```powershell
tailscale drive share docs "C:\Users\YourName\Documents\Shared"
tailscale drive list
```

macOS or Linux with the Tailscale CLI

```bash
tailscale drive share docs "$HOME/Shared"
tailscale drive list
```

Confirm `docs` appears in the output. In MeshArc, open **Files** and follow the network, device and share names shown. Try opening a small file first.

[Reference](https://tailscale.com/kb/1369/taildrive) · [Visual editor](https://tailscale.com/kb/1550/visual-editor)

## LocalSend · compatible transfers

1. Open LocalSend or JieChuan on the receiving device.
2. Connect both devices to the same tailnet (or the same Wi-Fi on LAN).
3. Pick the target in Transfer to send and accept on the receiver.

If you changed the default port (53317), update it in the device's port settings.

[Reference](https://localsend.org)

## Exit nodes · use a remote connection

1. Configure the remote computer to advertise itself as an exit node. Enable IP forwarding first on Linux.
2. Have the administrator approve the exit node and permit your account to use it.
3. Choose the node in **Settings → Network & connection → Exit node**.

Select **Do not use an exit node** to switch back. To reach nearby devices while using an exit node, turn on **Allow LAN access with exit node**.

On an authorized Linux exit node, advertise it with the following command.

```bash
sudo tailscale set --advertise-exit-node
```

[Reference](https://tailscale.com/kb/1103/exit-nodes)

## Subnet routes · reach LAN devices

1. Enable IP forwarding on a LAN computer or NAS and advertise the target subnet.
2. Have the administrator approve the route and grant access to the destination service.
3. Turn on Accept subnet routes in Settings → Network & connection to reach LAN IPs directly.

Avoid subnets that overlap with your current local Wi-Fi.

Replace the example subnet with the approved network. Include any other routes this device still needs to advertise.

```bash
sudo tailscale set --advertise-routes=192.168.1.0/24
```

[Reference](https://tailscale.com/kb/1019/subnets)

## Media · Jellyfin / Emby / Plex

1. Start Jellyfin, Emby, or Plex on your computer or NAS with remote access enabled.
2. Install HosPlayer on this device and join the same tailnet.
3. Open **Devices** and select the server. Check for media services, select a detected service and choose HosPlayer.

Sign in to your media library inside HosPlayer on first use.

## Sunshine · streaming preparation

1. Start Sunshine on your computer and install MoonlightOH on this device.
2. Connect both to the same tailnet and complete PIN pairing.
3. Launch streaming from device details. Choose the lower-bitrate profile when on relay.

One-tap launch requires a MoonlightOH build supporting the MeshArc launch contract. On older builds, copy the host address and add it manually.

## App lock / folder lock

1. Set up a system passcode or biometrics on your device.
2. Enable **App lock** or **Folder lock** in **Settings → Security**.
3. Authenticate when prompted. For a supported device folder in **Files**, choose **Lock folder** to protect that folder.

Locking protects local app access without changing remote share permissions.

## Appearance, animation & cache

1. Customize background, material level, home layout, and motion in Settings → Appearance & navigation.
2. Check storage usage under **Settings → Storage & cache**.
3. Export any received files you want to keep before choosing **Clear all local files**. This removes preview cache and received files in the app’s private directory. Remote Taildrive files are unaffected.
