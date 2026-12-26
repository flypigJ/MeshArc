# Develop MeshArc on Windows

[Documentation](README.md) · [Contributing](../CONTRIBUTING.md) · [macOS Debug notes](build-macos.md) · [Standalone core](https://github.com/flypigJ/tailscale-ohos-core)

## Choose the source version

Use the release tag when reproducing **MeshArc 2.3.0 / 200000022**. The default branch and release source differ. In particular, the [release build script](https://github.com/flypigJ/MeshArc/blob/v2.3.0/scripts/build.ps1) and [release example profile](https://github.com/flypigJ/MeshArc/blob/v2.3.0/build-profile.example.json5) support the unsigned product described below. Check [this branch's manifest](../AppScope/app.json5) before using its scripts.

From a parent directory, clone into a fresh directory. The checkout is detached at the tag. Use a separate branch for new work.

```powershell
git clone -c core.autocrlf=false --branch v2.3.0 https://github.com/flypigJ/MeshArc.git MeshArc-230
Set-Location MeshArc-230
git describe --tags --exact-match
Get-Content -Raw AppScope/app.json5
```

Run the remaining commands from the checkout root. Stop on any error. Keep your existing signed workspace and any local app data separate from the release checkout.

## How the pieces fit

| Layer | Responsibility |
| --- | --- |
| [ArkUI and application services](https://github.com/flypigJ/MeshArc/tree/v2.3.0/entry/src/main/ets) | Sign-in, accounts, device and file views, preferences and diagnostics |
| [VPN extension](https://github.com/flypigJ/MeshArc/blob/v2.3.0/entry/src/main/ets/vpnextensionability/TailscaleVpnExtensionAbility.ets) | System VPN configuration, addresses, routes, DNS, app coverage and TUN lifecycle |
| [C++ Node-API bridge](https://github.com/flypigJ/MeshArc/tree/v2.3.0/entry/src/main/cpp) | Native calls and asynchronous work for ArkTS |
| [Application Go bridge](https://github.com/flypigJ/MeshArc/blob/v2.3.0/native/go_bridge/main.go) | Backend, external TUN, peer state, file services, DNS and port forwarding |
| [Engine lock](https://github.com/flypigJ/MeshArc/blob/v2.3.0/native/engine-lock.json) | Tailscale 1.104.5, the OpenHarmony Go 1.27.3 port, compiler hashes and reviewed patches |

HarmonyOS owns the VPN interface. The extension restores the backend and passes the TUN descriptor to the patched `tsnet.Server`. File requests use the running backend. The port disables Linux socket-mark and namespace handling with `netns.SetEnabled(false)`.

**Use the app's pinned bridge.** The [standalone core](https://github.com/flypigJ/tailscale-ohos-core/blob/main/docs/integration.md#mesharc-compatibility) has 41 C exports. The application has 46, adding `TSBackendTrimMemory`, `TSBackendPeerSnapshot`, `TSBackendDNSConfig`, `TSBackendDNSRuntime` and `TSBackendPortForward`. The compiler identity and source locks also differ. Build the app from its own inputs.

Use the manifest, toolchain patch and lock from the **same checkout**. When switching revisions, compare the [default branch lock](../native/engine-lock.json) with the [2.3.0 lock](https://github.com/flypigJ/MeshArc/blob/v2.3.0/native/engine-lock.json). If the input hashes differ, prepare the matching toolchain in a separate directory to preserve your working copy.

## Prepare the workstation

- Windows x64, PowerShell 7.4 or newer, Git, `tar` and Node.js 24 for the host checks.
- DevEco Studio with the complete vendor HarmonyOS API 26 Release SDK. The recorded baseline is `26.0.0.105`. Include both HMS and OpenHarmony components. All products use `26.0.0` for compile, compatible and target SDK versions.
- The scripts look for `DEVECO_STUDIO_HOME`, `DEVECO_HOME` or the standard Windows installation. Use `DEVECO_SDK_HOME` for another complete SDK root.
- Network access for source archives, Tailscale, project dependencies and Go modules. Use a local filesystem that supports Git working trees and directory junctions.

For guide-only changes, [the focused documentation check](../CONTRIBUTING.md#propose-a-change) needs Node.js and the checkout. It does not require an SDK or a device.

## Prepare native inputs

### Check line endings before preparing the engine

The lock verifies file bytes. Five JSON manifests in the `v2.3.0` Git tree use LF where the lock expects CRLF. Other inputs already match a clean LF checkout. In a **fresh build checkout only**, run this PowerShell block before preparing the toolchain. It checks every candidate against the existing SHA-256 value before writing any file. If neither line ending matches, inspect the input and stop. Never edit hashes to silence a mismatch.

```powershell
$lock = Get-Content -Raw native/engine-lock.json | ConvertFrom-Json
$repairs = foreach ($file in $lock.inputs) {
    if ($file.path -notmatch '^patches/experimental/[A-Za-z0-9][A-Za-z0-9._-]*\.(json|patch)$') {
        throw "Unexpected path $($file.path)"
    }
    $path = (Resolve-Path -LiteralPath $file.path).Path
    if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -eq $file.sha256) { continue }
    $text = [IO.File]::ReadAllText($path)
    $lf = $text.Replace("`r`n", "`n")
    $crlf = $lf.Replace("`n", "`r`n")
    $match = $null
    foreach ($candidate in @($lf, $crlf)) {
        $bytes = [Text.Encoding]::UTF8.GetBytes($candidate)
        if ([Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($bytes)) -eq $file.sha256) {
            $match = [pscustomobject]@{ Path = $path; Bytes = $bytes }
            break
        }
    }
    if ($null -eq $match) { throw "Review changed input $($file.path)" }
    $match
}
foreach ($repair in $repairs) {
    [IO.File]::WriteAllBytes($repair.Path, $repair.Bytes)
    Write-Host "Restored locked bytes in $($repair.Path)"
}
```

A second run on matching inputs makes no changes. These byte adjustments belong to the local build checkout. Do not commit them.

### Prepare the application toolchain

If you already have the qualified application toolchain, set `$toolchain` to that directory and continue to [prepare Tailscale](#prepare-tailscale).

For a fresh replay, obtain the two official Go 1.27.3 archives named in the [K1 manifest](https://github.com/flypigJ/MeshArc/blob/v2.3.0/patches/experimental/k1-toolchain-manifest.json). Place `go1.27.3.src.tar.gz` and `go1.27.3.windows-amd64.zip` in `artifacts/kernel-k1/`. Keep the original archives there. Use a fresh bootstrap directory.

```powershell
$k1 = Get-Content -Raw patches/experimental/k1-toolchain-manifest.json | ConvertFrom-Json
$src = 'artifacts/kernel-k1/go1.27.3.src.tar.gz'
$zip = 'artifacts/kernel-k1/go1.27.3.windows-amd64.zip'
if ((Get-FileHash $src).Hash -ne $k1.sourceArchiveSha256) { throw 'Go source hash mismatch' }
if ((Get-FileHash $zip).Hash -ne $k1.bootstrapArchiveSha256) { throw 'Bootstrap hash mismatch' }
Expand-Archive -LiteralPath $zip -DestinationPath artifacts/kernel-k1/bootstrap-go1.27.3
$toolchain = & ./scripts/prepare-k1-toolchain.ps1
./scripts/build-k1-toolchain.ps1 -ToolchainRoot $toolchain
```

The [source replay](https://github.com/flypigJ/MeshArc/blob/v2.3.0/scripts/prepare-k1-toolchain.ps1) makes an isolated Git baseline and applies the reviewed port. The [bootstrap](https://github.com/flypigJ/MeshArc/blob/v2.3.0/scripts/build-k1-toolchain.ps1) checks its inputs and expects `go version go1.27.3 windows/amd64`. Matching the version alone is insufficient. The next step also checks the Windows compiler binaries.

### Prepare Tailscale

```powershell
./scripts/prepare-engine-inputs.ps1 -ToolchainRoot $toolchain
node scripts/verify-engine-inputs.cjs
```

The [preparation script](https://github.com/flypigJ/MeshArc/blob/v2.3.0/scripts/prepare-engine-inputs.ps1) checks out the pinned upstream source in `third_party/tailscale-1.104.5-dns-custom`. It applies the platform patch, cold-peer fix and additional DNS patches, then links the approved toolchain at `third_party/ohos-go-1.27.3`. The [verifier](https://github.com/flypigJ/MeshArc/blob/v2.3.0/scripts/verify-engine-inputs.cjs) checks source trees, changes, file bytes and compiler identity.

| Failure | Next action |
| --- | --- |
| `Locked input changed` | Compare the indicated manifest or patch with its source. Check the line-ending step in a clean checkout |
| `Unreviewed source baseline` or `Unreviewed source delta` | Inspect both working trees against the engine lock. Preserve edits and retry in a fresh checkout if necessary |
| `Unqualified compiler` | Match the approved Windows compiler binaries and bootstrap inputs. A stock Go installation or a separate port checkout will fail this gate |
| SDK or profile error | Check the complete SDK, product and signing settings. Keep secrets out of logs and public reports |

## Build a Debug HAP

Copy the example only if an ignored local profile does not already exist. Configure your own Debug signing in DevEco Studio and sync dependencies before building.

```powershell
if (!(Test-Path -LiteralPath build-profile.json5)) {
    Copy-Item -LiteralPath build-profile.example.json5 -Destination build-profile.json5
}
```

After IDE sync, run these checks and build from PowerShell.

```powershell
node --test --test-isolation=none scripts/test-engine-inputs.mjs scripts/test-feature-setup-guide.mjs
./scripts/build.ps1
```

The default path builds the Go library, runs Hvigor and verifies the generated HAP. Check `entry/build/default/outputs/default/`. The build can remove generated output for a different product. Preserve artifacts you need before switching products.

## Check an authorized device

Read the relevant [probe scripts](https://github.com/flypigJ/MeshArc/tree/v2.3.0/scripts) before running them. Some replace a signed app, launch it, change the VPN session or interact with the UI. Use a compatible signing identity and a device you are allowed to test. Do not uninstall to work around a signature mismatch.

| Goal | Check |
| --- | --- |
| Confirm the connected target | `hdc list targets` |
| Load the signed Debug HAP and check the engine | `./scripts/device-engine-probe.ps1` |
| Inspect a signed-out UI without signing out | In the 2.3.0 Debug build, open **Settings → About & help**, tap the app version five times and open **Preview signed-out screen** under engineering diagnostics |
| Test network or file behavior | Choose the matching VPN data, exit-node or Taildrive probe with a permitted peer. Verify the actual traffic or received file separately |

The [sign-in preview](https://github.com/flypigJ/MeshArc/blob/v2.3.0/entry/src/main/ets/components/SignInPreview.ets) uses sample states. It cannot authorize an account. Avoid pressing a real sign-out action during UI checks. Follow the [device checklist](harmonyos-ui-design-system.md) and record the device, window state and test result.

## Release maintenance

1. Check [AppScope/app.json5](https://github.com/flypigJ/MeshArc/blob/v2.3.0/AppScope/app.json5). Keep `versionName` numeric `X.Y.Z`. Confirm a major increment explicitly. A new upload takes the next `versionCode` after the highest production, public-test or invite-test code. Local-only builds do not consume a code. Retain a code only when promoting the identical tested package.
2. Complete the first entry in [ReleaseChangelog.ets](https://github.com/flypigJ/MeshArc/blob/v2.3.0/entry/src/main/ets/services/ReleaseChangelog.ets). Match both version fields, include dates in English and Chinese and supply real release notes. Obtain explicit confirmation of the notes and a decision on the release review before building, signing or publishing.
3. For an **unsigned** release use a separate checkout of the release source. Prepare the locked inputs, copy its [example profile](https://github.com/flypigJ/MeshArc/blob/v2.3.0/build-profile.example.json5) to `build-profile.json5` and sync dependencies. Keep `signingConfigs` empty with no product signing references. Use the release entry from the root.

```powershell
./scripts/build.ps1 -Product release -Unsigned
```

The release entry runs the changelog check first. The [artifact verifier](https://github.com/flypigJ/MeshArc/blob/v2.3.0/scripts/verify-artifacts.ps1) checks the release metadata, arm64 binaries, standalone HAP and embedded HAP. Look for the unsigned HAP under `entry/build/release/outputs/default/` and the APP under `build/outputs/release/`. The [published 2.3.0 files](getting-started.md#install) include an outer ZIP for the APP. Keep symbol archives private.

For a separately authorized signed release, verify the release profile, full certificate chain and matching keystore in an ignored local configuration. Use `./scripts/build.ps1 -Product release`. Never sign a Release with Debug credentials. The [signed diagnostic verifier](../scripts/verify-path-diagnostic.ps1) on this branch checks the approved certificate's SHA-256 fingerprint without requiring a certificate file in Git. It requires a signed diagnostic HAP. Review the pinned fingerprint when rotating the Release certificate.

Keep signing keys, certificates, profiles, local configuration and account data outside commits. See [Contributing](../CONTRIBUTING.md) and the [documentation index](README.md) for related checks.
