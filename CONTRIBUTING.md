# Contributing to MeshArc

[English overview](README.md) · [中文首页](README.zh-CN.md) · [Windows development](docs/development.md) · [macOS Debug](docs/build-macos.md)

## Report a problem

Start with [Troubleshooting](docs/troubleshooting.md) or [中文排障指南](docs/troubleshooting.zh-CN.md). Search [existing issues](https://github.com/flypigJ/MeshArc/issues) before opening a report. Include enough detail for another person to repeat the failure.

- App version and build number, installation source, device type, HarmonyOS version and UI language.
- The steps that first reproduce the problem, the expected result and what happened instead.
- For connection failures, whether IP access works, whether the name resolves and whether a network change, exit node, subnet route or per-app VPN is involved.
- For window problems, the window size or orientation and whether you minimized, restored or closed it. For file transfers, specify the protocol, direction, approximate size and first failing step.

Review diagnostic reports and screenshots before sharing. Remove names, login links, keys, tokens, device identifiers, tailnet addresses, local paths and signing details. For sensitive reports, use a private channel such as the feedback option in **Settings → About & help**. Check the message and attachments before sending.

For a defect reproducible with the separate 41-export library, use the [standalone core issue form](https://github.com/flypigJ/tailscale-ohos-core/issues/new/choose). MeshArc's own VPN extension, user interface, packaging and 46-export bridge belong here.

## Propose a change

1. For a larger change, explain the use case first. Keep each pull request focused and preserve existing protocols, persisted formats and user data.
2. Record the starting branch or tag. The release guides cover [`v2.3.0`](https://github.com/flypigJ/MeshArc/tree/v2.3.0). Check [AppScope/app.json5](AppScope/app.json5) on your working branch before making version assumptions.
3. Keep English project documentation and the corresponding Chinese user guides aligned. UI changes need matching English and Chinese resources. Check the [layout and interaction checklist](docs/harmonyos-ui-design-system.md) when touching ArkUI.
4. Add a behavior check for the issue and run the relevant tests. Distinguish host tests, compilation, installation and observed device behavior. Note untested platforms or scenarios.
5. Review `git diff --cached --stat` and `git diff --cached --check`. Exclude unrelated edits, generated packages, dependencies, captured documents, local research notes, certificates and credentials. Verify the Git author and commit email you intend to publish.

For user guide changes, run this from the project root with Node.js 24.

```bash
node --test --test-isolation=none scripts/test-feature-setup-guide.mjs
```

## Ways to help

Reports from phones, tablets and HarmonyOS PCs are welcome. Helpful cases include returning from browser sign-in, resizing windows, changing networks during a session, transferring files and recovering after screen-off. Use your own authorized test network. Keep device state intact.

Maintainers should follow the [release process](docs/development.md#release-maintenance) for packaging, signing and publication.

## License

Original material solely owned by flypigJ is licensed under [MITNC-1.0](LICENSE). Other contributors’ existing [BSD-3-Clause](LICENSE-BSD-3-Clause) grants remain in effect. Preserve existing copyright notices and third-party license terms when contributing.
