//
//  Profile.swift
//  step2: 准备/生成描述文件
//

import Foundation

enum Profile {

    struct Result {
        var ok: Bool
        var log: [String]
        var url: URL?
    }

    /// 从 App 内置资源读取 OTADelay 原版描述文件
    static func bundled(ipad: Bool) -> Data? {
        let name = ipad ? "ipados_delay" : "ios_delay"
        guard let path = Bundle.main.path(forResource: name, ofType: "mobileconfig") else {
            return nil
        }
        return FileManager.default.contents(atPath: path)
    }

    /// 生成自定义描述文件（改延迟天数/标题）
    static func generate(displayName: String, days: Int, org: String) -> Data? {
        var d = days
        if d < 1 { d = 1 }
        if d > 90 { d = 90 }

        let allowKeys = [
            "allowActivityContinuation", "allowAddingGameCenterFriends",
            "allowAirPlayIncomingRequests", "allowAirPrint",
            "allowAirPrintCredentialsStorage", "allowAirPrintiBeaconDiscovery",
            "allowAppCellularDataModification", "allowAppClips", "allowAppInstallation",
            "allowAppRemoval", "allowApplePersonalizedAdvertising", "allowAssistant",
            "allowAssistantWhileLocked", "allowAutoCorrection", "allowAutoUnlock",
            "allowAutomaticAppDownloads", "allowBluetoothModification", "allowBookstore",
            "allowBookstoreErotica", "allowCamera", "allowCellularPlanModification",
            "allowChat", "allowCloudBackup", "allowCloudDocumentSync",
            "allowCloudPhotoLibrary", "allowContinuousPathKeyboard", "allowDefinitionLookup",
            "allowDeviceNameModification", "allowDeviceSleep", "allowDictation",
            "allowESIMModification", "allowEnablingRestrictions", "allowEnterpriseAppTrust",
            "allowEnterpriseBookBackup", "allowEnterpriseBookMetadataSync",
            "allowEraseContentAndSettings", "allowExplicitContent",
            "allowFilesNetworkDriveAccess", "allowFilesUSBDriveAccess", "allowFindMyDevice",
            "allowFindMyFriends", "allowFingerprintForUnlock", "allowFingerprintModification",
            "allowGameCenter", "allowGlobalBackgroundFetchWhenRoaming",
            "allowInAppPurchases", "allowKeyboardShortcuts", "allowManagedAppsCloudSync",
            "allowMultiplayerGaming", "allowMusicService", "allowNews",
            "allowNotificationsModification", "allowOpenFromManagedToUnmanaged",
            "allowOpenFromUnmanagedToManaged", "allowPairedWatch", "allowPassbookWhileLocked",
            "allowPasscodeModification", "allowPasswordAutoFill",
            "allowPasswordProximityRequests", "allowPasswordSharing",
            "allowPersonalHotspotModification", "allowPhotoStream", "allowPredictiveKeyboard",
            "allowProximitySetupToNewDevice", "allowRadioService", "allowRemoteAppPairing",
            "allowRemoteScreenObservation", "allowSafari", "allowScreenShot",
            "allowSharedStream", "allowSpellCheck", "allowSpotlightInternetResults",
            "allowSystemAppRemoval", "allowUIAppInstallation",
            "allowUIConfigurationProfileInstallation", "allowUSBRestrictedMode",
            "allowUntrustedTLSPrompt", "allowVPNCreation", "allowVideoConferencing",
            "allowVoiceDialing", "allowWallpaperModification", "allowiTunes",
        ]

        var x: [String] = []
        x.append(#"<?xml version="1.0" encoding="UTF-8"?>"#)
        x.append(#"<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">"#)
        x.append(#"<plist version="1.0">"#)
        x.append("<dict>")
        x.append("  <key>PayloadContent</key>")
        x.append("  <array>")
        x.append("    <dict>")
        x.append("      <key>PayloadDescription</key>")
        x.append("      <string>Configures restrictions</string>")
        x.append("      <key>PayloadDisplayName</key>")
        x.append("      <string>Restrictions</string>")
        x.append("      <key>PayloadIdentifier</key>")
        x.append("      <string>com.apple.applicationaccess.\(UUID().uuidString)</string>")
        x.append("      <key>PayloadType</key>")
        x.append("      <string>com.apple.applicationaccess</string>")
        x.append("      <key>PayloadUUID</key>")
        x.append("      <string>\(UUID().uuidString)</string>")
        x.append("      <key>PayloadVersion</key>")
        x.append("      <integer>1</integer>")

        for k in allowKeys {
            x.append("      <key>\(k)</key>")
            x.append("      <true/>")
        }
        x.append("      <key>allowUnpairedExternalBootToRecovery</key>")
        x.append("      <false/>")

        // 核心
        x.append("      <key>enforcedSoftwareUpdateDelay</key>")
        x.append("      <integer>\(d)</integer>")
        x.append("      <key>forceDelayedSoftwareUpdates</key>")
        x.append("      <true/>")

        let forceFalse = [
            "forceAirDropUnmanaged", "forceAirPrintTrustedTLSRequirement",
            "forceAssistantProfanityFilter", "forceAuthenticationBeforeAutoFill",
            "forceAutomaticDateAndTime", "forceClassroomAutomaticallyJoinClasses",
            "forceClassroomRequestPermissionToLeaveClasses",
            "forceClassroomUnpromptedAppAndDeviceLock",
            "forceClassroomUnpromptedScreenObservation", "forceEncryptedBackup",
            "forceITunesStorePasswordEntry", "forceLimitAdTracking",
            "forceWatchWristDetection", "forceWiFiPowerOn", "forceWiFiWhitelisting",
        ]
        for k in forceFalse {
            x.append("      <key>\(k)</key>")
            x.append("      <false/>")
        }

        x.append("      <key>ratingApps</key><integer>1000</integer>")
        x.append("      <key>ratingMovies</key><integer>1000</integer>")
        x.append("      <key>ratingRegion</key><string>us</string>")
        x.append("      <key>ratingTVShows</key><integer>1000</integer>")
        x.append("      <key>safariAcceptCookies</key><integer>2</integer>")
        x.append("      <key>safariAllowAutoFill</key><true/>")
        x.append("      <key>safariAllowJavaScript</key><true/>")
        x.append("      <key>safariAllowPopups</key><true/>")
        x.append("      <key>safariForceFraudWarning</key><false/>")
        x.append("    </dict>")
        x.append("  </array>")
        x.append("  <key>PayloadDescription</key>")
        x.append("  <string>延迟 \(d) 天</string>")
        x.append("  <key>PayloadDisplayName</key>")
        x.append("  <string>\(displayName)</string>")
        x.append("  <key>PayloadIdentifier</key>")
        x.append("  <string>DhinakGOTADelay</string>")
        x.append("  <key>PayloadOrganization</key>")
        x.append("  <string>\(org)</string>")
        x.append("  <key>PayloadRemovalDisallowed</key>")
        x.append("  <false/>")
        x.append("  <key>PayloadType</key>")
        x.append("  <string>Configuration</string>")
        x.append("  <key>PayloadUUID</key>")
        x.append("  <string>\(UUID().uuidString)</string>")
        x.append("  <key>PayloadVersion</key>")
        x.append("  <integer>1</integer>")
        x.append("</dict>")
        x.append("</plist>")

        return x.joined(separator: "\n").data(using: .utf8)
    }

    /// 保存到 App 文档目录（方便用文件管理器查看/分享）
    @discardableResult
    static func saveToDocuments(_ data: Data, name: String) -> URL? {
        guard let dir = FileManager.default.urls(
            for: .documentDirectory, in: .userDomainMask).first else { return nil }
        let url = dir.appendingPathComponent(name)
        do {
            try data.write(to: url)
            return url
        } catch {
            return nil
        }
    }
}
