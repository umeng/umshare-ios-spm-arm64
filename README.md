# UMShare (UMSocial) iOS SDK · Swift Package Manager · Apple Silicon 模拟器版

友盟+ 社会化分享组件 UMSocial（UMShare）**v6.11.2** 的 Swift Package Manager 分发仓库，
**提供 M 系列（Apple Silicon）Mac 上原生 arm64 模拟器切片**，仅支持 **微信 / QQ / 新浪微博** 三个平台。

> **与 [`umshare-ios-spm`](https://github.com/umeng/umshare-ios-spm) 的区别**
>
> | | `umshare-ios-spm` | 本仓库 `umshare-ios-spm-arm64` |
> | --- | --- | --- |
> | 平台 | 微信/QQ/微博/支付宝/钉钉/抖音 | **仅微信/QQ/微博** |
> | 模拟器架构 | 仅 x86_64（需 Rosetta） | **arm64 + x86_64（原生）** |
> | 最低系统 | iOS 12.0 | **iOS 15.0** |
>
> 需要支付宝/钉钉/抖音，或需支持 iOS 12–14，请使用 `umshare-ios-spm`。
> 两个仓库的包声明名同为 `UMShare`，**请勿在同一 Target 中同时引入**。

本仓库按平台拆分为多个 library product，集成方按需添加。核心 `UMShare` 依赖友盟基础组件
UMCommon，已通过 [`umcommon-ios-spm`](https://github.com/umeng/umcommon-ios-spm) 声明，
**无需**再单独添加 UMCommon 包。

## Product 一览

| Product | 说明 | 依赖 |
| --- | --- | --- |
| `UMShare` | 分享核心（必选） | UMCommon |
| `UShareUI` | 分享 UI 面板 + `UMSocialSDKResources.bundle` | UMShare |
| `UMShareWeChat` | 微信分享/登录 | UMShare |
| `UMShareSina` | 新浪微博 | UMShare |
| `UMShareQQ` | QQ / QQ 空间 | UMShare |

> 每个平台 product 已内置对应的友盟适配器 + 第三方平台 SDK 二进制 + 资源包，
> 集成方只需添加对应 product，无需再手动引入微信/QQ 等原生 SDK。

## 版本对应关系

| SwiftPM tag | UMShare | UMCommon | UMDevice | 微信 OpenSDK | QQ TencentOpenAPI | 微博 WeiboSDK |
| --- | --- | --- | --- | --- | --- | --- |
| `6.11.2` | `6.11.2` | `7.7.0` | `3.6.0` | `2.1.0`（无支付） | `3.6.23` | `3.4.2` |

## 环境要求

- **iOS 15.0 及以上**（上游微信/QQ/微博 SDK 的最低系统要求）。
- Xcode 14.0 及以上（Package.swift 使用 Swift tools 5.7）。
- 真机 arm64；模拟器 **arm64 + x86_64**。Apple Silicon Mac 上可直接原生运行模拟器，
  **不需要** Rosetta，也**不需要**设置 `EXCLUDED_ARCHS`。

> ⚠️ 若工程里残留 `EXCLUDED_ARCHS[sdk=iphonesimulator*] = arm64`（旧版分享 SDK 的兼容配置），
> 请务必移除，否则模拟器构建会因架构被排除而失败。

## 集成步骤

1. **File → Add Package Dependencies**，输入：

   ```text
   https://github.com/umeng/umshare-ios-spm-arm64.git
   ```

2. 依赖规则选 **Exact Version**，填 `6.11.2`。
3. 按需勾选 product：至少选 `UMShare`；需要分享面板再选 `UShareUI`；
   需要哪个平台就选哪个 `UMShare<平台>`。

或在 `Package.swift` 中：

```swift
dependencies: [
    .package(url: "https://github.com/umeng/umshare-ios-spm-arm64.git", exact: "6.11.2")
],
targets: [
    .target(name: "App", dependencies: [
        .product(name: "UMShare", package: "umshare-ios-spm-arm64"),
        .product(name: "UShareUI", package: "umshare-ios-spm-arm64"),
        .product(name: "UMShareWeChat", package: "umshare-ios-spm-arm64"),
        .product(name: "UMShareQQ", package: "umshare-ios-spm-arm64"),
        .product(name: "UMShareSina", package: "umshare-ios-spm-arm64"),
    ])
]
```

代码中：

```objc
@import UMCommon;
@import UMShare;
```

```swift
import UMCommon
import UMShare
```

初始化与平台配置请参考 [友盟分享官方文档](https://devs.umeng.com/docs/128606/detail/193653)。

## ⚠️ 集成必读

### 1. 必须添加 `-ObjC` 链接标志

UMShare 及各平台适配器均为**静态库**，其中包含大量 Objective-C 分类（Category）。
请在 App Target 的 **Build Settings → Other Linker Flags** 中添加 `-ObjC`，
否则分类方法不会被加载，运行时会出现 `unrecognized selector` 或平台 handler 找不到。
（CocoaPods 会自动加此标志，SwiftPM 不会，需手动添加。）

### 2. 资源 Bundle 需拍平到 App 根目录

`UMSocialSDKResources.bundle`、`WeiboSDK.bundle`、`TencentOpenApi_IOS_Bundle.bundle`
已随对应 product 通过 SwiftPM 资源机制打包。但 UMSocial 源码通过 **主 Bundle 根目录** 查找资源：

```objc
NSString *p = [[[NSBundle mainBundle] resourcePath]
    stringByAppendingPathComponent:@"UMSocialSDKResources.bundle"];
```

而 SwiftPM 会把资源放进带命名空间的资源包
（`App.app/UMShare_UMSocialUI.bundle/UMSocialSDKResources.bundle`），两者路径不一致，
会导致**分享面板图标与多语言缺失**。

**推荐做法**：给 App Target 添加一个 Run Script Build Phase，放在 **Copy Bundle Resources 之后**，
并在 Build Settings 中设置 `ENABLE_USER_SCRIPT_SANDBOXING = NO`：

```bash
APP="${BUILT_PRODUCTS_DIR}/${UNLOCALIZED_RESOURCES_FOLDER_PATH}"
cd "$APP" || exit 0
for b in UMSocialSDKResources.bundle WeiboSDK.bundle TencentOpenApi_IOS_Bundle.bundle; do
  for src in */"$b"; do
    [ -d "$src" ] && /usr/bin/ditto "$src" "$b"
  done
done
```

`ditto` 覆盖合并，无需先删除；glob 兼容任意命名空间前缀。
也可手动把 `Sources/<平台>/` 下的 bundle 拖入 **Copy Bundle Resources**，但每次更新包后需重复操作。

### 3. QQ 需在 `LSApplicationQueriesSchemes` 补齐白名单

QQ SDK 3.6.23 会探测若干新增 scheme。若未声明，控制台会出现
`-canOpenURL: failed ... This app is not allowed to query for scheme ...`，
QQ SDK 的部分能力探测会退化。建议在 App 的 `Info.plist` 中补充：

```xml
<key>LSApplicationQueriesSchemes</key>
<array>
    <string>mqqapi</string>
    <string>mqq</string>
    <string>mqqopensdkcheckauth</string>
    <string>mqqopensdknopasteboard</string>
    <string>mqqopensdknopasteboardios16</string>
    <string>mqqguild</string>
    <string>tim</string>
    <string>weixin</string>
    <string>weixinULAPI</string>
    <string>sinaweibo</string>
    <string>weibosdk</string>
</array>
```

### 4. 微信 Universal Link

微信 OpenSDK 2.x 依赖 Universal Link 回跳，请在 App 的 **Signing & Capabilities** 中添加
**Associated Domains**，并在微信开放平台配置对应的 Universal Link。
QQ 3.6.23 同样使用 Universal Link 签名机制回跳。

## 仓库结构

```
umshare-ios-spm-arm64/
├── Package.swift
├── Frameworks/                            # 6 个 xcframework
│   ├── UMShare.xcframework                # 核心
│   ├── UShareUI.xcframework               # UI
│   ├── UMSocialWeChatAdapter.xcframework  # 友盟适配器 ×3
│   ├── UMSocialSinaAdapter.xcframework
│   ├── UMSocialQQAdapter.xcframework
│   └── WechatOpenSDK.xcframework          # 微信第三方 SDK
└── Sources/                               # 5 个 shim target（承载依赖/资源/linker 设置）
    ├── UMShareCore/  UMSocialUI/
    └── UMShare{WeChat,Sina,QQ}/
```

每个 xcframework 均包含 `ios-arm64` 与 `ios-arm64_x86_64-simulator` 两个切片。

> `binaryTarget` 无法声明依赖、资源与 linker 设置，故每个二进制都配一个 shim Swift target
> 承载这些能力（详见 `Package.swift` 注释）。
>
> QQ 与微博的友盟适配器已静态包含完整第三方 SDK，因此不再单独提供
> `TencentOpenAPI` / `WeiboSDK` 的 binaryTarget——重复链接会导致数百个 duplicate symbol。

## Demo 示例

纯 SwiftPM 集成的示例工程见 [share_SPM_arm64_sample](https://github.com/umeng/share_SPM_arm64_sample)，
克隆后用 Xcode 打开即可编译运行，Demo应用可在arm64虚拟机上正常运行。

## 许可

SDK 为友盟版权所有的闭源二进制组件；各第三方平台 SDK 版权归对应平台所有，
使用须遵循友盟及第三方 SDK 相关协议。
