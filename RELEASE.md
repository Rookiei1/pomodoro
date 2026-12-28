# 番茄钟 1.1.0 发布说明

[公开仓库](https://github.com/Rookiei1/pomodoro) 的默认分支是 `main`。使用 XcodeGen 生成 `Pomodoro.xcodeproj` 和共享方案 `Pomodoro`。TestFlight 上传使用 macos-26、Xcode 26.6、iOS 26 系列 SDK、Ruby 3.3 与 fastlane 2.241.0。模拟器测试和 [Release 编译检查](https://github.com/Rookiei1/pomodoro/actions/workflows/verify-release.yml) 使用 macos-15 和 Xcode 26.3，独立于签名流程。支持 iOS 17 及以上的 iPhone。

## Apple 注册

团队为 `NGV55K28X8`。[Identifiers](https://developer.apple.com/account/resources/identifiers/list) 中需要两个 Explicit iOS App ID 和各自的 App Store 分发描述文件。

| 目标 | Bundle ID | 归档位置 |
| --- | --- | --- |
| Pomodoro | `com.rookiei1.pomodoro` | `Pomodoro.app` |
| Pomodoro Widgets | `com.rookiei1.pomodoro.widgets` | `Pomodoro.app/PlugIns/PomodoroWidgets.appex` |

两个目标均使用 Keychain Sharing 的 `NGV55K28X8.com.rookiei1.pomodoro.timeline` 访问组。主应用启用 NSSupportsLiveActivities。没有远程推送、额外的后端加密和自定义加密算法。测试目标不打包。

[App Store Connect → Apps](https://appstoreconnect.apple.com/apps) 中只需一个主应用记录。先按主 Bundle ID 核对已有记录。如需新建，选择 iOS、名称「极简番茄钟 Pomodoro」、简体中文、`com.rookiei1.pomodoro`、SKU `pomodoro-iphone-001`。名称若被占用可用「专注番茄钟 - 极简专注计时」。账号持有人负责会员状态和 Apple 协议。

## 发布凭据

[Actions Secrets](https://github.com/Rookiei1/pomodoro/settings/secrets/actions) → New repository secret。Name 填左列，Secret 填对应的值。已有配置只补缺项。不要在代码、日志、Issue 或聊天中粘贴私钥和密码。

| Name | Secret 的来源 |
| --- | --- |
| `ASC_KEY_ID` | [用户和访问](https://appstoreconnect.apple.com/access/users) → 集成 → App Store Connect API → 团队密钥的 Key ID |
| `ASC_ISSUER_ID` | 同一团队密钥的 Issuer ID |
| `ASC_PRIVATE_KEY` | 与 Key ID 匹配的完整 .p8，保留首尾行和换行。下载后自行安全备份 |
| `MATCH_PASSWORD_NEXT` | 原有签名库的解密口令，映射到 MATCH_PASSWORD |
| `SIGNING_CERTIFICATE_ID` | 现有分发证书 ID `WUS3HDT696`，使用前核对有效期和团队 |
| `SIGNING_STORE_URL` | 私有签名仓库 `git@github.com:Rookiei1/nofap-signing.git` |
| `SIGNING_DEPLOY_KEY` | 在私库已获只读权限的 SSH Deploy Key 所对应的私钥 |

使用有权管理对应 App、证书和描述文件的 Team API Key。只读 match 从私有签名库的 `signing-assets-v2` 分支解密并验证现有证书与私钥。所有操作都禁止将签名文件放进公开仓库。工作流使用临时钥匙串，结束时清理临时密钥。

## 操作

打开 [TestFlight 工作流](https://github.com/Rookiei1/pomodoro/actions/workflows/testflight.yml) → Run workflow，选择 `main`。仅仓库所有者可以触发执行。先确认 [Test](https://github.com/Rookiei1/pomodoro/actions/workflows/test.yml) 对应源码的模拟器测试结果。

1. `diagnose` 只读核对两个 App ID、主应用记录、Apple 权限、私有签名库解密和签名身份。若团队密钥或会员不可用，先处理相应缺项。
2. `bootstrap` 仅在首次准备或缺少描述文件时运行。可登记缺失的 App ID，使用现有证书准备两份描述文件。App Store Connect 应用记录需由有权限的账号在网页创建。不会申请或撤销证书。
3. `release` 只读获取已有描述文件，运行单元测试并按当前版本查询最新构建号。Release 归档和 IPA 均检查主程序、扩展、证书、共享访问组与版本一致性。上传后等待处理并查询构建状态和内部组关联数。
4. 在 [Apps](https://appstoreconnect.apple.com/apps) → 番茄钟 → TestFlight 确认构建已处理、合规问题已解决、指定内部组已关联构建。若上传后轮询超时，先查对应版本和构建号。工作流不发送邀请，不提交外部 Beta 审核或 App Store 审核。

## 真机核对

- 首次允许通知，分别在前台、后台、锁屏下核对到点提醒、暂停、继续与跳过。关闭提醒后检查旧请求已取消。
- 小、中、大号桌面组件与三种锁屏形态分别添加两套组件。切换皮肤并核对刷新，从组件暂停和继续，点统计跳转并对照七日数据。
- 检查锁屏实时活动及灵动岛的展开、紧凑与最小形态。在 iOS 18 及以上添加控制中心按钮。核对首次解锁前后状态。
- 从旧版本升级并验证标签与历史保留。一个周期后检查长休、跨午夜和重启后的统计是否准确。
