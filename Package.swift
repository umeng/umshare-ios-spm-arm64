// swift-tools-version:5.7

import PackageDescription

// NOTE: UMSocial ships prebuilt static frameworks/libraries. SwiftPM binary
// targets cannot declare dependencies, resources or linker settings, so every
// binary is paired with a lightweight "shim" Swift target that carries:
//   * the transitive dependency on UMCommon / UMShare core,
//   * required system frameworks & libraries (from the original podspec), and
//   * any resource bundle.
// Every xcframework ships ios-arm64 (device) plus ios-arm64_x86_64-simulator,
// so the iOS Simulator runs natively on Apple Silicon — no Rosetta and no
// EXCLUDED_ARCHS workaround. The upstream WeChat/QQ/Weibo SDKs require
// iOS 15.0, which sets this package's minimum deployment target.
let package = Package(
    name: "UMShare",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "UMShare", targets: ["UMShareCore"]),
        .library(name: "UShareUI", targets: ["UMSocialUI"]),
        .library(name: "UMShareWeChat", targets: ["UMShareWeChat"]),
        .library(name: "UMShareSina", targets: ["UMShareSina"]),
        .library(name: "UMShareQQ", targets: ["UMShareQQ"]),
    ],
    dependencies: [
        .package(url: "https://github.com/umeng/umcommon-ios-spm.git", exact: "7.7.0"),
    ],
    targets: [
        // MARK: - Core
        .binaryTarget(name: "UMShare", path: "Frameworks/UMShare.xcframework"),
        .target(
            name: "UMShareCore",
            dependencies: [
                "UMShare",
                .product(name: "UMCommon", package: "umcommon-ios-spm"),
            ],
            path: "Sources/UMShareCore",
            linkerSettings: [
                .linkedLibrary("sqlite3"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("WebKit"),
            ]
        ),

        // MARK: - UI
        .binaryTarget(name: "UShareUI", path: "Frameworks/UShareUI.xcframework"),
        .target(
            name: "UMSocialUI",
            dependencies: ["UShareUI", "UMShareCore"],
            path: "Sources/UMSocialUI",
            resources: [.copy("UMSocialSDKResources.bundle")],
            linkerSettings: [
                .linkedFramework("QuartzCore"),
            ]
        ),

        // MARK: - WeChat (微信)
        // The WeChat adapter is reduced, so WechatOpenSDK is linked separately.
        .binaryTarget(name: "UMSocialWeChatAdapter", path: "Frameworks/UMSocialWeChatAdapter.xcframework"),
        .binaryTarget(name: "WechatOpenSDK", path: "Frameworks/WechatOpenSDK.xcframework"),
        .target(
            name: "UMShareWeChat",
            dependencies: ["UMSocialWeChatAdapter", "WechatOpenSDK", "UMShareCore"],
            path: "Sources/UMShareWeChat",
            linkerSettings: [
                .linkedFramework("SystemConfiguration"),
                .linkedFramework("CoreTelephony"),
                .linkedLibrary("sqlite3"),
                .linkedLibrary("c++"),
                .linkedLibrary("z"),
            ]
        ),

        // MARK: - Sina Weibo (新浪微博)
        // UMSocialSinaAdapter already statically bundles the full WeiboSDK
        // (official adapter). Linking a separate WeiboSDK binary as well would
        // produce duplicate symbols, so the adapter alone is used here.
        .binaryTarget(name: "UMSocialSinaAdapter", path: "Frameworks/UMSocialSinaAdapter.xcframework"),
        .target(
            name: "UMShareSina",
            dependencies: ["UMSocialSinaAdapter", "UMShareCore"],
            path: "Sources/UMShareSina",
            resources: [.copy("WeiboSDK.bundle")],
            linkerSettings: [
                .linkedFramework("SystemConfiguration"),
                .linkedFramework("CoreTelephony"),
                .linkedFramework("ImageIO"),
                .linkedFramework("Photos"),
                .linkedFramework("Security"),
                .linkedFramework("CoreText"),
                .linkedFramework("QuartzCore"),
                .linkedFramework("CoreGraphics"),
                .linkedFramework("WebKit"),
                .linkedLibrary("sqlite3"),
                .linkedLibrary("z"),
            ]
        ),

        // MARK: - QQ
        // UMSocialQQAdapter already statically bundles the full TencentOpenAPI
        // (official adapter). Linking a separate TencentOpenAPI binary as well
        // would produce duplicate symbols, so the adapter alone is used here.
        .binaryTarget(name: "UMSocialQQAdapter", path: "Frameworks/UMSocialQQAdapter.xcframework"),
        .target(
            name: "UMShareQQ",
            dependencies: ["UMSocialQQAdapter", "UMShareCore"],
            path: "Sources/UMShareQQ",
            resources: [.copy("TencentOpenApi_IOS_Bundle.bundle")],
            linkerSettings: [
                .linkedFramework("SystemConfiguration"),
                .linkedLibrary("c++"),
            ]
        ),
    ]
)