# Troubleshoot MeshArc 2.3.0

[简体中文](troubleshooting.zh-CN.md) · [Installation and sign-in](getting-started.md) · [Feature setup](feature-setup.md)

Start with the first step that fails. Keep your current account and app data while testing. Changing the server, signing out or reinstalling can make the original problem harder to reproduce.

## Installation and sign-in

| Symptom | What to check |
| --- | --- |
| A GitHub download will not install | The HAP and the APP in the ZIP are unsigned. [Check the package](getting-started.md#verify-a-github-download), signing identity and device compatibility. Use AppGallery for a regular installation |
| Initialization times out | Check network access and the selected server. Choose **Retry initialization**. For Headscale, confirm the complete address with your administrator |
| The browser never opens | Check the default browser. Retry from MeshArc. If the browser opens, finish authorization there and return to the app |
| A device key fails | Use a device auth key for the selected server. Check expiry and whether a one-time key already enrolled the device |
| Waiting for approval | Ask the administrator to check the pending device. Keep the existing login while you wait |

## Connected but unable to reach a service

1. Check that both devices are online in the same network. On the remote device, confirm the service is running and listening on the intended address and port.
2. In **Devices**, copy the remote Tailscale IP and try it in the correct client. Check the protocol, port and access rules. If only one app fails, review **Settings → Network & connection → Per-app VPN**. Check its exact bundle name, then reconnect after changes.
3. If the IP works but the name fails, copy the device’s MagicDNS name. Check the tailnet's [DNS settings](https://tailscale.com/kb/1081/magicdns) and **Use MagicDNS**. Disconnect to edit a custom resolver or search domain. Save and reconnect before retesting.
4. If a LAN address fails, verify the subnet router, published prefix, approval, account access and **Accept subnet routes**. Check for an overlapping Wi-Fi subnet.
5. If traffic fails with an exit node, check its availability and approval. **Allow LAN access with exit node** controls nearby LAN access. Changing or disabling the exit node changes where your traffic goes.

A device ping tests reachability at that moment. Test the application itself before drawing conclusions about DNS, routing or file access.

## Test a device path

1. Connect the VPN. Open **Settings → About & help → Diagnostics and fault reports → Direct path diagnostics**.
2. Choose **Start 3-minute capture**. Reproduce the delay or network change while capture is active.
3. Choose the affected online device and tap **Test path**. Automatic mode checks up to three devices. Select one to see its individual result. Wait at least 30 seconds between probes.
4. Record whether the last result was direct, peer relay or DERP relay. If no usable reply arrived, check both endpoints. Route choice can change when either network changes.
5. Choose **Stop and retain capture**, then **Save ZIP to Files** to review it locally. **Stop and share report** opens the system share sheet.

The report is redacted. Check what you are sharing, including screenshots and filenames, before posting. Capturing a report does not send it automatically.

## Files, windows and background use

| Symptom | What to check |
| --- | --- |
| No Taildrop receiver | Verify **Send Files**, personal ownership and that the other device can receive files. Check [Taildrop requirements](https://tailscale.com/kb/1106/taildrop) |
| A text transfer fails during preparation | Keep the draft open, check local storage and retry. Look for a UTF-8 `.txt` file at the destination |
| A Taildrive folder is missing or read-only | Verify the share on its host and the exact read or write grant. If prompted, authenticate locally to unlock a protected folder |
| A port forward cannot listen | Pick an unused local port. Check whether another enabled rule uses the same protocol and port |
| A PC window disappears on close | Restore a minimized window from the Dock. Under **Settings → Background running → When closing the window**, choose **Ask every time** to undo a remembered choice |
| Connection drops after locking or switching networks | Record the time, network change and whether reopening MeshArc restored traffic. Review **Background running**. Automatic protection can increase power use and system power policies still apply |

If the problem persists, search [existing issues](https://github.com/flypigJ/MeshArc/issues) and use the [report checklist](../CONTRIBUTING.md#report-a-problem).
