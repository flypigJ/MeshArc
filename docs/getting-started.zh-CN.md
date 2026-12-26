# 安装 MeshArc 并首次连接

[English](getting-started.md) · [项目主页](../README.zh-CN.md) · [功能指南](feature-setup.zh-CN.md) · [常见问题](troubleshooting.zh-CN.md)

以下步骤对应 [MeshArc 2.3.0](https://github.com/flypigJ/MeshArc/releases/tag/v2.3.0)（`200000022`）。已经安装好应用，可以[直接从登录开始](#登录)。

## 安装

日常使用请在设备上打开[华为应用市场](https://appgallery.huawei.com/app/detail?id=io.github.tailscaleohos)。商店可安装的版本和设备范围以页面显示为准，可能与 GitHub 有所不同。

GitHub 上的两个包面向 **arm64 / HarmonyOS API 26.0.0**，均为**未签名包**。具备相应证书和授权文件的开发者可自行签名后安装 HAP。APP 用于分发，不能直接当作 HAP 安装。自行编译 Debug 请看[开发说明](development.md)。

| 下载 | 内容与用途 |
| --- | --- |
| [未签名 HAP](https://github.com/flypigJ/MeshArc/releases/download/v2.3.0/MeshArc-2.3.0-200000022-arm64-unsigned.hap) | 可供开发者签名的应用模块 |
| [未签名 APP 压缩包](https://github.com/flypigJ/MeshArc/releases/download/v2.3.0/MeshArc-2.3.0-200000022-arm64-unsigned.app.zip) | 解压一层得到 `.app` 和 `.app.sha256`。APP 内含 HAP |
| [SHA256SUMS.txt](https://github.com/flypigJ/MeshArc/releases/download/v2.3.0/SHA256SUMS.txt) | 下载的 HAP 和 ZIP 各自的 SHA-256 摘要 |

不同签名身份可能导致覆盖安装失败。请先核对安装来源和签名。卸载可能清除本机账号状态和已接收的文件。

### 校验 GitHub 下载文件

把需要的包和同一发布页的 `SHA256SUMS.txt` 放在同一目录，在该目录打开 PowerShell。按文件名找到对应行，核对完整的 SHA-256 值。

下载 HAP 时，运行以下命令。

```powershell
Get-Content -LiteralPath .\SHA256SUMS.txt
Get-FileHash -Algorithm SHA256 -LiteralPath .\MeshArc-2.3.0-200000022-arm64-unsigned.hap
```

下载 APP 时，先打开 `SHA256SUMS.txt`，找到以 `.app.zip` 结尾的一行，与下面命令的结果对照。

```powershell
Get-FileHash -Algorithm SHA256 -LiteralPath .\MeshArc-2.3.0-200000022-arm64-unsigned.app.zip
```

确认 ZIP 摘要一致后，在同一下载目录运行以下命令。请使用新的解压目录，再把 APP 的摘要与包内的校验文件对照。

```powershell
Expand-Archive -LiteralPath .\MeshArc-2.3.0-200000022-arm64-unsigned.app.zip -DestinationPath .\MeshArc-230
Get-Content -LiteralPath .\MeshArc-230\MeshArc-2.3.0-200000022-arm64-unsigned.app.sha256
Get-FileHash -Algorithm SHA256 -LiteralPath .\MeshArc-230\MeshArc-2.3.0-200000022-arm64-unsigned.app
```

摘要不一致时请停止使用该文件。校验通过后，仍需完成签名步骤。

## 登录

1. 在要访问的电脑、NAS 或服务器上安装 [Tailscale](https://tailscale.com/download)，确认要加入的专用网络（tailnet）。
2. 在「连接你的设备」中，使用默认 Tailscale 服务器可直接点「确认并继续」。使用 Headscale 时，点服务器一行，输入管理员提供的地址，再点「确认服务器」。如有账号选择页，选中目标账号。
3. 点「使用浏览器登录」，在系统浏览器中完成授权并返回 MeshArc。若管理员提供了设备入网密钥，点「使用设备密钥登录」，再次确认服务器后再提交。API 管理令牌和 OAuth 客户端密钥不能用于设备入网。
4. 若提示设备待批准，请等待管理员批准。一次性密钥提交超时后，先检查账号和设备列表，避免重复提交已用过的密钥。

登录地址和密钥要与目标网络对应，请勿分享给他人。Taildrop、Taildrive 等功能能否使用还取决于控制服务器和网络策略。

## 检查连接

1. 先断开其他系统 VPN。在 MeshArc 中发起连接，允许系统 VPN 请求。
2. 打开「设备」，选择一台在线电脑，复制它的 Tailscale IP。
3. 尝试打开一个确定已启动的服务。访问 NAS 管理页时，保留原来的 HTTP 或 HTTPS 协议和端口，把主机地址换成 NAS 的 Tailscale IP。访问远程桌面时，在远程桌面客户端填入该地址。
4. 用 IP 访问成功后，再试设备的 [MagicDNS 名称](https://tailscale.com/kb/1081/magicdns)。新配置默认开启「使用 MagicDNS」。测延迟成功只能说明探测收到了响应，仍需实际打开目标服务。

设备重启后，打开 MeshArc 手动重连。鸿蒙电脑上关闭窗口时选择「最小化」，稍后可从快捷栏恢复。已记住的操作可在「设置 → 后台运行 → 关闭窗口时」修改。

## 接下来

- 在「设置 → 帮助 → 使用指南」离线查看操作步骤。
- 按[功能指南](feature-setup.zh-CN.md)设置分应用 VPN、端口映射、文件传输、远程文件夹、出口节点和串流。
- 如果卡在登录或服务打不开，先按[常见问题](troubleshooting.zh-CN.md)逐步检查，保留应用数据。
