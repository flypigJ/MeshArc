# MeshArc feature setup guide

[Project overview](../README.md) · [中文](feature-setup.zh-CN.md)

Open **Settings → Help → User guide** for the offline version. The commands below run on the remote computer. Check the account, addresses and access scope before using an example.

## Connect & access devices

Confirm the Tailscale server or enter your Headscale URL. Select your account and choose **Sign in with browser**. If your administrator provided a device key, choose **Use an auth key** instead. Return to MeshArc after browser authorization. If initialization times out, check the server and network, then choose **Retry initialization**.

1. Sign in to the same network on your computer or NAS and in MeshArc. Check the server address first if you use Headscale.
2. Tap Connect and allow the system VPN request.
3. Open Devices to find the other device and copy its IP.

The Use MagicDNS switch is on by default. If a device name fails, try its Tailscale IP.

### Devices, per-app VPN and diagnostics

- In **Devices**, long-press a device and choose **Pin** to keep it near the top of its group. While connected, choose **Ping** on an online device for a new latency measurement. Offline devices do not receive background pings.
- To set up per-app routing, disconnect first. Open **Settings → Network & connection → Per-app VPN**. Choose **Only listed apps** or **Exclude listed apps**, enter one bundle name per line and save. Use **Default** to clear this account's list. MeshArc reapplies its own list on reconnect and cannot import a list from system settings.
- On a HarmonyOS PC, closing a window can minimize MeshArc or exit it. Change a remembered choice in **Settings → Background running → When closing the window**.

For an intermittent relay or high latency, open **Settings → About & help → Diagnostics and fault reports → Direct path diagnostics**. Start a three-minute capture, reproduce the issue, select the affected device and choose **Test path**. Automatic mode tests up to three devices. Wait 30 seconds between probes. A result describes that measurement only. Network and NAT conditions determine whether a direct path is possible.

Choose **Stop and share report** or stop the capture and use **Save ZIP to Files**. Review the report before sharing it. Keep auth keys, authorization links and private network details out of public issues.

[Reference](https://login.tailscale.com/admin/machines)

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

1. Enable Send Files in the admin console under Settings → General.
2. Sign in with the same personal account on both devices.
3. Select a device in Transfer to send files or photos, and save received items to Files or Photos.

Tagged or shared devices aren't eligible for personal Taildrop. On macOS, enable Tailscale under System Settings → Sharing.

For plain text, choose **Transfer → [receiving device] → Text**, enter the message and tap **Send**. Taildrop delivers a UTF-8 `.txt` file. If preparation fails, the draft stays open so you can retry.

[Reference](https://tailscale.com/kb/1106/taildrop)

## Taildrive · remote folders

1. In Access controls, grant your account drive:share, drive:access, and tailscale.com/cap/drive.
2. Share a local folder from a computer running Tailscale 1.64+.
3. Open Files in MeshArc and browse by device → share.

The sample policy is read-only (ro). Change it to rw if you need to upload or edit files.

Replace `you@example.com` and `docs` with the intended identity and share. Have an administrator merge the required entries into the existing policy. The example grants read access.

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

```text
Windows (PowerShell):
tailscale drive share docs "C:\Users\YourName\Documents\Shared"

macOS / Linux:
tailscale drive share docs "$HOME/Shared"

Check published shares:
tailscale drive list
```

[Reference](https://tailscale.com/kb/1369/taildrive) · [Visual editor](https://tailscale.com/kb/1550/visual-editor)

## LocalSend · compatible transfers

1. Open LocalSend or JieChuan on the receiving device.
2. Connect both devices to the same tailnet (or the same Wi-Fi on LAN).
3. Pick the target in Transfer to send and accept on the receiver.

If you changed the default port (53317), update it in the device's port settings.

[Reference](https://localsend.org)

## Exit nodes · use a remote connection

1. Enable Run exit node on the remote computer (enable IP forwarding first on Linux).
2. Approve the exit node in Machines → Edit route settings.
3. Select it in Settings → Network & connection, and enable LAN access if needed.

Choose Not using exit node anytime to restore normal routing.

```text
sudo tailscale set --advertise-exit-node
```

[Reference](https://tailscale.com/kb/1103/exit-nodes)

## Subnet routes · reach LAN devices

1. Enable IP forwarding on a LAN computer or NAS and advertise the target subnet.
2. Approve the subnet in Machines → Edit route settings.
3. Turn on Accept subnet routes in Settings → Network & connection to reach LAN IPs directly.

Avoid subnets that overlap with your current local Wi-Fi.

Replace the example subnet with the approved network. Include any other routes this device still needs to advertise.

```text
sudo tailscale set --advertise-routes=192.168.1.0/24
```

[Reference](https://tailscale.com/kb/1019/subnets)

## Media · Jellyfin / Emby / Plex

1. Start Jellyfin, Emby, or Plex on your computer or NAS with remote access enabled.
2. Install HosPlayer on this device and join the same tailnet.
3. Open device details on Home and tap the detected media service to launch.

Sign in to your media library inside HosPlayer on first use.

## Sunshine · streaming preparation

1. Start Sunshine on your computer and install MoonlightOH on this device.
2. Connect both to the same tailnet and complete PIN pairing.
3. Launch streaming from device details. Choose the lower-bitrate profile when on relay.

One-tap launch requires a MoonlightOH build supporting the MeshArc launch contract. On older builds, copy the host address and add it manually.

## App lock / folder lock

1. Set up a system passcode or biometrics on your device.
2. Enable App lock or Taildrive folder lock in Settings → Security.
3. Authenticate once to activate. Protected views will require unlock on entry.

Locking protects local app access without changing remote share permissions.

## Appearance, animation & cache

1. Customize background, material level, home layout, and motion in Settings → Appearance & navigation.
2. View storage usage and clear temporary cache in Settings → Storage & cache.
3. Visual preferences take effect immediately.

Clearing local cache never deletes files on remote Taildrive shares.
