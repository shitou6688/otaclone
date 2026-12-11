//
//  MobileAsset.swift
//  step3: 写入 MobileAsset 配置（复刻 OTADelay 的 982 字节 plist）
//

import Foundation

enum MobileAsset {

    struct Result {
        var ok: Bool
        var log: [String]
    }

    /// OTADelay 3.1 内嵌 mobileasset.plist 的精确复刻
    static func buildConfig(audience: String = C.audience,
                            server: String = C.serverURL) -> [String: Any] {
        return [
            "MobileAssetAssetAudience": audience,
            "MobileAssetSUAllowOSVersionChange": false,
            "MobileAssetSUAllowSameVersionFullReplacement": false,
            "MobileAssetServerURL-com.apple.MobileAsset.SoftwareUpdate": server,
            "MobileAssetServerURL-com.apple.MobileAsset.MobileSoftwareUpdate.UpdateBrain": server,
            "MobileAssetServerURL-com.apple.MobileAsset.RecoveryOSUpdate": server,
            "MobileAssetServerURL-com.apple.MobileAsset.RecoveryOSUpdateBrain": server,
        ]
    }

    /// 写入全部三处路径（iOS 各版本读写位置不同）
    static func apply(audience: String = C.audience,
                      server: String = C.serverURL) -> Result {
        var log: [String] = []
        let dict = buildConfig(audience: audience, server: server)

        var anyOk = false
        for path in C.mobileAssetPaths {
            let (ok, msg) = Supervision.writePlist(path, dict)
            if ok {
                anyOk = true
                log.append("✓ " + path.split(separator: "/").suffix(2).joined(separator: "/"))
            } else {
                log.append("· 跳过 " + path.split(separator: "/").suffix(1).joined() + ": " + msg)
            }
        }

        log.append("")
        log.append("Audience: \(audience)")
        log.append("Server:   \(server)")

        // 重启资产守护进程让配置生效
        log.append("")
        log.append("--- 重载守护进程 ---")
        log.append(contentsOf: RootHelper.reloadAssetDaemons())

        return Result(ok: anyOk, log: log)
    }

    /// 读取当前配置
    static func current() -> [String: Any]? {
        for p in C.mobileAssetPaths {
            if let d = Supervision.readPlist(p), !d.isEmpty {
                return d
            }
        }
        return nil
    }

    /// 清除配置（恢复默认）
    static func clear() -> Result {
        var log: [String] = []
        var anyOk = false
        for path in C.mobileAssetPaths {
            if FileManager.default.fileExists(atPath: path) {
                do {
                    try FileManager.default.removeItem(atPath: path)
                    log.append("✓ 已删除 " + path)
                    anyOk = true
                } catch {
                    log.append("✗ 删除失败 " + path)
                }
            }
        }
        log.append(contentsOf: RootHelper.reloadAssetDaemons())
        return Result(ok: anyOk, log: log)
    }
}
