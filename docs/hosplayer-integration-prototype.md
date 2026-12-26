# MeshArc × HosPlayer 联动协议

[用户操作](feature-setup.zh-CN.md) · [开发说明](development.md) · [启动代码](https://github.com/flypigJ/MeshArc/blob/v2.3.0/entry/src/main/ets/services/HosPlayerLauncher.ets)

## 调用流程

在 MeshArc 2.3.0 中，用户从设备详情选择已识别的媒体服务并选用 HosPlayer。MeshArc 生成服务器导入 URI，构造隐式 Want，再在主线程通过 [UIAbilityContext.startAbility](https://developer.huawei.com/consumer/cn/doc/harmonyos-references/js-apis-inner-application-uiabilitycontext) 交由系统处理。接收端需要支持此导入协议。

MeshArc 只交接媒体服务器的类型、地址和显示名称。用户名、密码、Access Token 以及其他登录凭据仍由 HosPlayer 自行获取和保存。

## URI 约定

```text
hosplayer://server/import
  ?protocolVersion=1
  &type=jellyfin
  &endpoint=http%3A%2F%2F100.64.0.10%3A8096
  &name=%E5%AE%B6%E5%BA%AD%20NAS
```

| 字段 | 约定 |
| --- | --- |
| `protocolVersion` | 当前固定为 `1` |
| `type` | MeshArc 已识别的媒体服务类型，例如 `jellyfin`、`emby` 或 `plex` |
| `endpoint` | 完整的 HTTP/HTTPS 服务器地址，使用 URL 编码 |
| `name` | 用户可见的设备与服务器名称，使用 URL 编码 |

URI 禁止携带用户名、密码、Access Token、URL fragment 或其他凭据。服务器地址必须使用 HTTP/HTTPS、长度不超过 2048 个字符，并且不能包含 userinfo。

显示名称去除空白后不能为空，长度上限为 96。传入的地址需来自已识别的服务，不要把账号密钥或会话参数拼接到地址中。

```ets
const want: Want = {
  action: 'ohos.want.action.viewData',
  uri: this.buildUri(request)
}
await this.context.startAbility(want)
```

这里使用 Stage 模型的本机调用。Want 只设置动作和 URI，系统负责解析可处理该协议的应用。调用返回后仍需在播放器中完成登录，验证服务器能否打开。

## 服务探测

[服务探测](https://github.com/flypigJ/MeshArc/blob/v2.3.0/entry/src/main/ets/services/MediaServiceProbeService.ets)按目标设备维护结果缓存。默认端口和响应判断见 [Go 桥接层](https://github.com/flypigJ/MeshArc/blob/v2.3.0/native/go_bridge/backend.go)。

- `8096/tcp`：`/System/Info/Public` 与 `/emby/System/Info/Public`
- `8920/tcp`：相同的 HTTPS 端点，此处仅用于发现服务，后续登录前需核实目标服务器
- `32400/tcp`：Plex `/identity`

端口开放不会被视为发现成功。Jellyfin 和 Emby 必须返回包含明确 `ProductName` 的公共系统信息；Plex 必须返回带 `machineIdentifier` 和 `version` 的 `MediaContainer`。探测通过 Tailscale 内置 netstack 发起，结果会缓存，且每个设备只保留同类服务的一个首选地址。

## 无服务器验证

1. 在“设置 → 关于与帮助”连续点击应用版本 5 次进入工程模式。
2. 展开“工程诊断”。
3. 点击“运行媒体服务离线自检”。
4. 预期结果：

   ```text
   PASS · 媒体服务识别 4/4 · HosPlayer 参数协议通过
   ```

5. 点击“复制 HosPlayer 导入链接”可检查完整 URI；其中应包含 `/server/import` 和 `endpoint=`，且不包含凭据。

离线自检使用内置 Jellyfin、Emby、Plex 和非媒体 HTTP 响应样本，不访问网络。

## 日志

诊断事件只记录动作、结果、服务类型和路径类型，不记录服务器地址、设备名称或凭据。主要事件包括：

- `media_probe_start` / `media_probe_success` / `media_probe_no_service`
- `media_service_detected`
- `hosplayer_launch_attempt` / `hosplayer_launch_success` / `hosplayer_launch_failed`
- `media_self_test_started` / `media_self_test_passed` / `media_self_test_failed`

VPN Extension 同时输出不含地址的 HiLog：

```text
Media service probe started
Media service probe completed. available=true|false
```
