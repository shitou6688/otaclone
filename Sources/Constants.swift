//
//  Constants.swift
//  复刻 OTADelay 的全部常量
//

import Foundation

enum C {

    // MARK: - 路径（与 OTADelay 完全一致）

    /// 监管配置
    static let cloudConfigDir =
        "/var/containers/Shared/SystemGroup/systemgroup.com.apple.configurationprofiles/Library/ConfigurationProfiles"
    static let cloudConfigPath = cloudConfigDir + "/CloudConfigurationDetails.plist"
    static let userSettingsPath = cloudConfigDir + "/UserSettings.plist"

    /// purplebuddy（跳过设置向导）
    static let buddyPath = "/var/mobile/Library/Preferences/com.apple.purplebuddy.plist"

    /// MobileAsset 配置（三处，按 iOS 版本择一或全写）
    static let mobileAssetPaths = [
        "/var/Managed Preferences/mobile/com.apple.MobileAsset.plist",
        "/var/mobile/Managed Preferences/mobile/com.apple.MobileAsset.plist",
        "/var/mobile/Library/Preferences/com.apple.MobileAsset.plist",
    ]

    /// OTA 资产目录
    static let assetDirMain = "/var/MobileSoftwareUpdate/MobileAsset/AssetsV2"
    static let assetDirV2 = "/var/MobileAsset/AssetsV2"
    static let assetDirOld = "/var/MobileAsset/Assets"
    static let assetType = "com_apple_MobileAsset_SoftwareUpdate"

    // MARK: - OTADelay 硬编码值

    /// 复刻自 OTADelay 3.1 内嵌 mobileasset.plist
    static let audience = "c724cb61-e974-42d3-a911-ffd4dce11eda"
    static let serverURL = "https://mesu.apple.com/assets/tvOS15DeveloperSeed"

    // MARK: - Apple 公开 OTA 清单
    static let publicCatalog =
        "https://mesu.apple.com/assets/com_apple_MobileAsset_SoftwareUpdate/com_apple_MobileAsset_SoftwareUpdate.xml"

    // MARK: - SkipSetup

    /// iOS 14 保守版（37 项，去掉新系统才有的键）
    static let skipSetupIOS14: [String] = [
        "WiFi", "Location", "Restore", "SIMSetup", "Android", "AppleID", "TOS",
        "Siri", "ScreenTime", "Diagnostics", "SoftwareUpdate", "Passcode", "Biometric",
        "Payment", "Zoom", "DisplayTone", "MessagingActivationUsingPhoneNumber",
        "HomeButtonSensitivity", "CloudStorage", "ScreenSaver", "Keyboard",
        "PreferredLanguage", "SpokenLanguage", "WatchMigration", "OnBoarding",
        "TVProviderSignIn", "TVHomeScreenSync", "Privacy", "TVRoom",
        "iMessageAndFaceTime", "AppStore", "Multitasking",
        "AccessibilityAppearance", "Welcome", "Appearance",
        "RestoreCompleted", "UpdateCompleted",
    ]

    /// 完整 42 项（iOS 15+）
    static let skipSetupFull: [String] = [
        "WiFi", "Location", "Restore", "SIMSetup", "Android", "AppleID", "IntendedUser", "TOS",
        "Siri", "ScreenTime", "Diagnostics", "SoftwareUpdate", "Passcode", "Biometric", "Payment",
        "Zoom", "DisplayTone", "MessagingActivationUsingPhoneNumber", "HomeButtonSensitivity",
        "CloudStorage", "ScreenSaver", "TapToSetup", "Keyboard", "PreferredLanguage", "SpokenLanguage",
        "WatchMigration", "OnBoarding", "TVProviderSignIn", "TVHomeScreenSync", "Privacy", "TVRoom",
        "iMessageAndFaceTime", "AppStore", "Safety", "Multitasking", "ActionButton", "TermsOfAddress",
        "AccessibilityAppearance", "Welcome", "Appearance", "RestoreCompleted", "UpdateCompleted",
    ]

    static var iosMajor: Int {
        ProcessInfo.processInfo.operatingSystemVersion.majorVersion
    }

    static func skipSetupList() -> [String] {
        iosMajor <= 14 ? skipSetupIOS14 : skipSetupFull
    }

    // MARK: - 目标版本（与 OTADelay 一致）

    static let targetVersion = "18.7.8"
    static let targetBuild = "22H352"
    static let delayDays = 90
}
