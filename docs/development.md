# Developing MeshArc

[Project overview](../README.md) · [Contributing](../CONTRIBUTING.md)

MeshArc is a native HarmonyOS NEXT client built around the Tailscale userspace engine. This guide covers the public source tree and the repository's Windows / PowerShell build and HDC workflow.

## Architecture

```text
ArkTS / ArkUI application
  └─ VpnExtensionAbility
      └─ C++ Node-API bridge
          └─ OpenHarmony arm64 Go shared library
              └─ Tailscale 1.104.5 userspace engine
                  └─ HarmonyOS vpn-tun file descriptor
```

| Path | Responsibility |
| --- | --- |
| `entry/src/main/ets/` | UI, application services and VPN Extension lifecycle. |
| `entry/src/main/cpp/` | Node-API bridge between ArkTS and Go. |
| `native/go_bridge/` | Tailscale integration, routing, device discovery and file services. |
| `patches/` | OpenHarmony Go and Tailscale integration patches. |
| `scripts/` | Build, artifact verification and physical-device probes. |
| `AppScope/app.json5` | Application identity and source-of-truth version values. |

### Port-specific constraints

- The OpenHarmony Go port uses Linux build tags, but app processes cannot use tailscaled's Linux socket-mark / network-namespace bypass. The bridge disables it with `netns.SetEnabled(false)`.
- A local `tsnet.Server` patch accepts an externally owned `tun.Device`. HarmonyOS owns interface and route creation; the platform interface is `vpn-tun`.
- The VPN Extension restores the persistent backend in its own process and restarts the engine with the HarmonyOS TUN descriptor. File-service operations use that running backend through the existing request protocol.
- **Use MagicDNS** is on by default. DNS and per-app VPN settings take effect when the VPN configuration is created.
- [The engine lock](../native/engine-lock.json) pins Tailscale `1.104.5` and the qualified OpenHarmony Go `1.27.3` toolchain.
- Diagnostics must redact authentication URLs, keys, node identities, tailnet addresses, local paths and signing information.

## Prepare the environment

A fresh clone is **not yet a one-command build**. Native toolchains, upstream source trees and local signing configuration are intentionally excluded from Git.

1. Install DevEco Studio with the complete vendor HarmonyOS SDK, including HMS and OpenHarmony components. Use Release SDK `26.0.0.105` for arm64. Compile, compatible and target SDK versions are all `26.0.0`. See [the example build profile](../build-profile.example.json5). An incomplete, locally assembled SDK can compile successfully yet fail at runtime when an HMS module is missing.
2. Make DevEco Studio discoverable through `DEVECO_STUDIO_HOME`, `DEVECO_HOME`, or the standard Windows install location. `DEVECO_SDK_HOME` can select the SDK used by the build scripts.
3. Install PowerShell 7, Git and Node.js. Prepare the qualified OpenHarmony Go 1.27.3 toolchain. This repository does not include the toolchain binaries.
4. In a fresh checkout, run `pwsh -NoProfile -File scripts/prepare-engine-inputs.ps1 -ToolchainRoot <qualified-toolchain-directory>`. This prepares `third_party/ohos-go-1.27.3` and `third_party/tailscale-1.104.5-dns-custom`. Run `node scripts/verify-engine-inputs.cjs` to check both against the lock.
5. Copy `build-profile.example.json5` to the ignored `build-profile.json5`, configure your own local development signing through DevEco Studio, and sync project dependencies in the IDE. The example deliberately contains no signing credentials.

Keep private keys, keystores, passwords and provisioning profiles out of Git. The original maintainer's signing material is not needed for a contributor build.

## Build a development HAP

Run from the repository root in PowerShell after preparing the environment:

```powershell
.\scripts\build.ps1
```

This calls the Go bridge build, invokes Hvigor for the default product, and verifies the generated artifacts.

## Install and check a physical device

Connect one unlocked USB device with development access enabled. The engine probe uses HDC to install the locally signed HAP and launch the app:

```powershell
.\scripts\device-engine-probe.ps1
.\scripts\device-backend-probe.ps1
```

After completing login and connecting the system VPN, choose checks relevant to your change:

```powershell
.\scripts\device-vpn-data-probe.ps1
.\scripts\device-exit-node-probe.ps1
.\scripts\device-taildrive-probe.ps1
.\scripts\device-user-ui-probe.ps1 -SkipInstall
```

Read each script's parameters and prerequisites first. Probes can install or replace the app and interact with its UI; route, exit-node and file-service checks need corresponding peers and permissions. The UI probe must not activate the destructive logout action.

Previous engineering checks recorded browser-login persistence, TUN traffic, reconnect and reboot recovery, approved subnet-route delivery, and traffic through an exit node. These are historical device observations, not a guarantee for every device or OS build. Long-session and network-transition testing remains valuable.

To inspect sign-in without logging out, open **Settings → About & help** in a Debug build. Tap the version five times, scroll to **Preview signed-out screen** and choose a scenario. The preview uses sample data and leaves the active session unchanged. It cannot authorize a real account. The preview entry is only available in Debug.

## Release maintenance

The maintainer must complete these checks before a Release build, signature, promotion or publication.

1. Complete the first entry in [`ReleaseChangelog.ets`](../entry/src/main/ets/services/ReleaseChangelog.ets), including real Chinese and English dates and non-placeholder changes. Its version values must match [`AppScope/app.json5`](../AppScope/app.json5).
2. Obtain the maintainer's explicit confirmation that the release notes are complete and their decision on a full release review.
3. For unsigned distribution, use a fresh build directory with the example profile as `build-profile.json5`. Keep `signingConfigs` empty and omit product signing references. Keep the local signing profile in its original checkout. Prepare the same locked engine inputs and sync dependencies.
4. Build and verify the HAP and APP with the repository entry point.

   ```powershell
   .\scripts\build.ps1 -Product release -Unsigned
   ```

   The script rejects a signing configuration or a stale signed HAP. It verifies the release HAP and the copy packaged inside the APP. Publish only the unsigned artifacts and their checksums. The symbol archive stays local.

For a separately authorized **signed** release, verify the Release profile and complete certificate chain against the private keystore in the ignored signing configuration. Use `.\scripts\build.ps1 -Product release` without `-Unsigned`. Never use a debug identity to sign a Release.

Keep `versionName` in numeric `X.Y.Z` form. A new uploaded package uses exactly one more than the highest `versionCode` already used across production and test tracks. Local-only rebuilds do not consume a code. Major-version changes require explicit maintainer confirmation.

## Further reading

- [Taildrop implementation and data flow](taildrop-technical-plan.md)
- [HosPlayer server-import contract](hosplayer-integration-prototype.md)
- [HarmonyOS UI design conventions](harmonyos-ui-design-system.md)
- [Earlier user-facing changelog](../CHANGELOG.md)
