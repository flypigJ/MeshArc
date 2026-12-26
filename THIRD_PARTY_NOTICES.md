# Third-party notices

Original material solely owned by flypigJ is licensed under [MITNC-1.0](LICENSE). Other contributors’ existing [BSD-3-Clause](LICENSE-BSD-3-Clause) grants remain in effect. This license does not replace the licenses or copyright notices of third-party components, including code adapted from upstream projects.

## Tailscale

MeshArc integrates the Tailscale userspace networking engine. The [MeshArc v2.3.0 engine lock](https://github.com/flypigJ/MeshArc/blob/v2.3.0/native/engine-lock.json) pins [Tailscale v1.104.5](https://github.com/tailscale/tailscale/tree/v1.104.5) and identifies the downstream patches. Earlier releases used other versions, including [v1.86.5](https://github.com/tailscale/tailscale/tree/v1.86.5).

Copyright (c) 2020 Tailscale Inc & AUTHORS.

The upstream BSD 3-Clause License is reproduced in [LICENSES/Tailscale.txt](LICENSES/Tailscale.txt). Retain upstream copyright headers, attribution and license notices when modifying or redistributing Tailscale-derived code.

## Other dependencies

The [OpenHarmony Go toolchain](https://gitcode.com/openharmony-sig/ohos_golang_go), Go modules, native libraries and HarmonyOS packages retain their respective licenses. Their terms are not replaced by MeshArc's project license.

The [standalone core](https://github.com/flypigJ/tailscale-ohos-core/blob/main/NOTICE.md) documents its extraction and patch provenance separately. This file records the Tailscale notice and covers only part of the transitive dependency inventory. Distributions must also include the notices required by the dependencies actually included in that build.

Tailscale, HarmonyOS, LocalSend and HosPlayer names and marks belong to their respective owners. MeshArc is an independent community project and is not affiliated with or endorsed by Tailscale Inc.
