# Build a Debug HAP on macOS

[Development](development.md) · [Source for 2.3.0](https://github.com/flypigJ/MeshArc/tree/v2.3.0) · [Contributing](../CONTRIBUTING.md)

The macOS [build entry](../scripts/build.sh) supports the **default Debug product**. It verifies the SDK, invokes the [Go build](../scripts/build-go.sh) and runs Hvigor `assembleHap`. The script rejects Release and unknown products.

Use the [Windows release workflow](development.md#release-maintenance) for release packaging. The steps below describe the checked-in shell scripts. They require prepared native inputs. A successful macOS native build of this release has not been established by the Windows checks.

## Prerequisites

- Git and DevEco Studio for macOS with the full API 26 Release SDK, including the arm64 native tools and sysroot. The script uses the bundled Node.js runtime and JBR.
- A dedicated application checkout for [`v2.3.0`](https://github.com/flypigJ/MeshArc/tree/v2.3.0) if you are reproducing that release. Keep the build inputs and any artifacts you want to retain separate from other products.
- The application's OpenHarmony **Go 1.27.3** source tree and host compiler, and the **Tailscale 1.104.5** source tree with the exact platform, cold-peer and DNS patches in the [engine lock](../native/engine-lock.json). The stock Go binary cannot build this target. The [separate core toolchain](https://github.com/flypigJ/tailscale-ohos-core/blob/main/docs/build.md) has a different identity.

## Check inputs first

Run from the application root. The usual DevEco location is `/Applications/DevEco-Studio.app/Contents`. Change it if necessary. Set `DEVECO_SDK_HOME` to an alternate SDK root only when it contains `default/openharmony/native`.

```bash
export DEVECO_STUDIO_HOME=/Applications/DevEco-Studio.app/Contents
export PATH="$DEVECO_STUDIO_HOME/tools/node/bin:$PATH"
export OHOS_GO_ROOT="$HOME/.ohos-go-build/ohos-go-1.27.3"
test -x "$OHOS_GO_ROOT/bin/go"
node scripts/verify-engine-inputs.cjs
```

Set `OHOS_GO_ROOT` to your actual prepared compiler checkout. If unset, the shell tries the internal-disk location above, then `third_party/ohos-go-1.27.3`. The patched dependency belongs in `third_party/tailscale-1.104.5-dns-custom`.

The [input verifier](../scripts/verify-engine-inputs.cjs) checks Git tree IDs, changed files, source hashes and compiler version. The Windows binary checks are specific to Windows. If the verifier reports `Changed engine input`, review [the manifest line endings](development.md#check-line-endings-before-preparing-the-engine) in a clean checkout. Preserve the lock and local changes. The included shell scripts do not bootstrap the Go port or replay the application patch set.

## Configure and build

Create the ignored local profile only when it is missing.

```bash
if [ ! -e build-profile.json5 ]; then
  cp build-profile.example.json5 build-profile.json5
fi
```

Open the checkout in DevEco Studio, configure your own local Debug signing if you need an installable HAP, and sync dependencies. Save any previous Release output you need elsewhere before starting. The Debug entry removes generated Release output directories.

```bash
./scripts/build.sh
```

Check `entry/build/default/outputs/default/` for the HAP. The Go build also copies `libtailscale_go.so` and the matching header into `entry/libs/arm64-v8a/`. Device installation, loading and traffic checks remain separate.

## If the build stops

| Symptom | Check |
| --- | --- |
| Missing Hvigor or native SDK | Confirm the DevEco application path, wrapper and complete SDK. Verify API 26 and SDK release type |
| Toolchain or dependency mismatch | Check the source trees and hashes against the lock. Earlier Go 1.24 and Tailscale 1.86.5 instructions apply to historical commits |
| `signal: bus error` during toolchain work | Use a local filesystem that reliably supports executable memory mappings. The script keeps Go caches under `$HOME/.ohos-go-build` |
| Module downloads fail | Check your network and `GOPROXY`. The script respects an existing value |

Host-side shell fixtures live in [test-macos-build.mjs](../scripts/test-macos-build.mjs). They use temporary inputs to exercise command selection and failure handling. A fixture result alone cannot verify the native SDK, signature or device behavior.
