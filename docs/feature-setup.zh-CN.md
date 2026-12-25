# MeshArc 功能开启指南

[项目主页](../README.md) · [English](feature-setup.md)

在「设置」的「帮助」分组中打开「使用指南」即可离线阅读。下文的命令在远端电脑上执行。先确认账号、目标和访问范围，示例仅供参考。

## 连接与设备访问

确认 Tailscale 默认服务器或输入自建 Headscale 地址。选好账号后点「使用浏览器登录」，授权完成后返回 MeshArc。管理员已提供密钥时可选「使用设备密钥登录」。如果初始化超时，检查网络和服务器地址后点「重新初始化」。

1. 在电脑或 NAS 上登录与 MeshArc 相同的网络。
2. 点击「连接」，允许系统 VPN 请求。
3. 在「设备」中找到在线设备，打开详情并复制其 IP。

「使用 MagicDNS」默认开启。如果设备名无法访问，可先尝试 Tailscale IP。

### 设备、分应用 VPN 与诊断

- 在「设备」中长按某台设备，点「置顶」。VPN 已连接时，长按在线设备并点「测延迟」可立即发起一次探测。
- 先断开 VPN，再到「设置 → 网络与连接 → 分应用 VPN」。选择「仅名单内应用」或「排除名单内应用」，每行输入一个包名，保存后重连。选「默认」并保存可清除当前名单。MeshArc 按服务器和账号保存自己的名单，无法导入系统设置里的名单。
- 鸿蒙电脑上可在关闭窗口时选择最小化或退出。在「设置 → 后台运行 → 关闭窗口时」可修改记住的选择。

遇到延迟过高或频繁中继，可进入「设置 → 关于与帮助 → 诊断与故障报告 → 直连路径诊断」。开始 3 分钟采集，在问题网络下复现，选择目标设备并点「探测路径」。自动模式最多选 3 台，两次探测至少间隔 30 秒。结果只反映当次路径，能否直连还取决于网络和 NAT 条件。

点「停止并分享报告」，或停止采集并保留记录，再点「保存 ZIP 到文件」。分享前先检查内容，勿在公开反馈中粘贴密钥、授权链接或私有网络信息。

[参考资料](https://login.tailscale.com/admin/machines)

## 连接后能做什么？

打开「设备」，点选一台在线设备，复制它的 Tailscale IP。MeshArc 负责打通网络，接下来用对应的客户端访问服务。

| 想做什么 | 对端准备 | 在鸿蒙设备上操作 |
| --- | --- | --- |
| 远程操作电脑 | 开启远程桌面服务并授权账号。使用串流时，在电脑上运行 Sunshine。 | 在配套远程桌面客户端输入电脑的 Tailscale IP。使用 Sunshine 时，先用 MoonlightOH 与电脑配对，再从设备详情启动串流。 |
| 访问 NAS | 确认管理页面的协议和端口，并允许从专用网络访问。 | 在浏览器中输入 NAS 地址，沿用正确的协议和端口。NAS 未安装 Tailscale 时，可通过获批的子网路由访问它的局域网地址。 |
| 发一份文件 | 让符合 Taildrop 接收条件的设备登录并保持在线。 | 打开「传输」，选中设备，先发送一个小文件，再到对端确认收到。 |
| 浏览远程文件夹 | 发布 Taildrive 文件夹并授予访问权限。 | 打开「文件」，依次选择电脑和共享文件夹。先确认能读取，再尝试上传。 |

如果设备在线却打不开服务，先检查服务是否启动、端口是否正确、访问策略是否允许。能用 IP 访问但设备名打不开时，再检查 MagicDNS。

## Taildrop · 收发文件

1. 管理员在管理后台「Settings → General」开启 Send Files。
2. 发送端和接收端使用同一个个人账号登录，并保持在线。
3. 在「传输」页选择设备发送文件或照片，收到的内容可保存至文件或图库。

带标签或他人共享的设备不支持个人 Taildrop。macOS 首次使用需在系统「共享」扩展中勾选 Tailscale。

发送文字时，在「传输」中找到可发送的设备，点「文本」，输入内容后点「发送」。对端会收到 UTF-8 编码的 `.txt` 文件。若准备失败，草稿会留在输入框中，可直接重试。

[参考资料](https://tailscale.com/kb/1106/taildrop)

## Taildrive · 远程文件夹

1. 在管理后台 Access controls 为账号添加 drive:share、drive:access 属性及 tailscale.com/cap/drive 授权。
2. 在电脑终端运行共享命令（Tailscale 1.64+），发布本地文件夹。
3. 连接后打开「文件」页，按「设备 → 共享名」浏览内容。

只读策略禁止上传和删除文件。如果需要写入，请管理员核对共享范围并授予写权限。

将 `you@example.com` 和 `docs` 替换为需要的账号和共享名。下例仅授予读取权限，由管理员把相关条目合并到现有策略。不要覆盖原策略。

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

[参考资料](https://tailscale.com/kb/1369/taildrive) · [可视化编辑器](https://tailscale.com/kb/1550/visual-editor)

## LocalSend · 兼容传输

1. 在接收端打开 LocalSend 或捷传，保持接收服务开启。
2. 跨网传输时两端连接同一 tailnet，局域网内保持同一 Wi-Fi。
3. 在「传输」页选择目标设备发送，并在接收端确认。

若接收端修改过默认端口（53317），可在设备端口设置中同步修改。

[参考资料](https://localsend.org)

## 出口节点 · 使用远端网络

1. 在作为出口的电脑客户端开启「Run exit node」（Linux 需先开启 IP 转发）。
2. 在管理后台 Machines → Edit route settings 批准该出口节点。
3. 在「设置 → 网络与连接」选择该节点。需同时访问当前局域网时开启「允许本地网络访问」。

切回「不使用出口节点」即可恢复常规网络。

```text
sudo tailscale set --advertise-exit-node
```

[参考资料](https://tailscale.com/kb/1103/exit-nodes)

## 子网路由 · 访问内网设备

1. 在内网电脑或 NAS 开启 IP 转发，并发布目标网段路由。
2. 在管理后台 Machines → Edit route settings 批准该子网路由。
3. 在「设置 → 网络与连接」开启「接受子网路由」，连接后直接用内网原 IP 访问。

请避免目标网段与当前所连 Wi-Fi 网段重叠。

将示例网段替换为获准共享的网段，并保留该设备已在发布的其他路由。

```text
sudo tailscale set --advertise-routes=192.168.1.0/24
```

[参考资料](https://tailscale.com/kb/1019/subnets)

## 媒体库 · Jellyfin / Emby / Plex

1. 在电脑或 NAS 启动 Jellyfin、Emby 或 Plex，并确认允许局域网/远程访问。
2. 手机安装 HosPlayer，并与服务端连接同一 tailnet。
3. 在主页打开设备详情，点击已识别的媒体服务直接跳转播放。

首次进入请在播放器内登录你的媒体库账号。

## Sunshine · 游戏串流准备

1. 在电脑启动 Sunshine，手机安装 MoonlightOH 客户端。
2. 两端连接同一 tailnet，首次使用完成 PIN 码配对。
3. 在设备详情点击桌面串流一键拉起。中继连接时建议选用低码率配置。

旧版客户端若不支持一键拉起，可复制 Tailscale IP 手动添加主机。

## 应用锁 / 文件夹锁

1. 确保已在系统设置中开启锁屏密码、指纹或面容识别。
2. 前往「设置 → 安全」，开启「应用锁」或「Taildrive 文件夹锁」。
3. 验证系统身份后即刻生效，再次进入受保护内容时需验证解锁。

锁定仅保护本机访问，不改变远端设备的共享权限。

## 外观、动画与缓存

1. 在「设置 → 外观与导航」调整背景图片、沉浸材质、主页布局与动效风格。
2. 在「设置 → 存储与缓存」查看空间占用，按需清理预览缓存或已接收文件。
3. 所有界面与导航偏好即时生效。

清理本机缓存不会影响远端共享文件夹中的内容。
