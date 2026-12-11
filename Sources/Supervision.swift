//
//  Supervision.swift
//  step1: 开启监管 / step5: 抹除监管
//

import Foundation

enum Supervision {

    struct Result {
        var ok: Bool
        var log: [String]
    }

    // MARK: - 写 plist 通用

    @discardableResult
    static func writePlist(_ path: String, _ dict: [String: Any]) -> (Bool, String) {
        guard let data = try? PropertyListSerialization.data(
            fromPropertyList: dict, format: .xml, options: 0) else {
            return (false, "序列化失败")
        }

        let url = URL(fileURLWithPath: path)
        let dir = url.deletingLastPathComponent()

        if !FileManager.default.fileExists(atPath: dir.path) {
            try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        }

        do {
            try data.write(to: url, options: .atomic)
            return (true, "已写入 \(url.lastPathComponent)")
        } catch let e as NSError {
            return (false, "写入失败: \(e.localizedDescription) [errno \(e.code)]")
        }
    }

    static func readPlist(_ path: String) -> [String: Any]? {
        guard let d = FileManager.default.contents(atPath: path) else { return nil }
        return (try? PropertyListSerialization.propertyList(
            from: d, options: [], format: nil)) as? [String: Any]
    }

    // MARK: - step1 开启监管

    static func enable(org: String) -> Result {
        var log: [String] = []

        // 1. purplebuddy —— 必须先写，否则设置向导会卡住
        let buddy: [String: Any] = [
            "SetupDone": true,
            "SetupFinishedAllSteps": true,
            "UserChoseLanguage": true,
        ]
        let (bOk, bMsg) = writePlist(C.buddyPath, buddy)
        log.append((bOk ? "✓" : "✗") + " purplebuddy: " + bMsg)

        // 2. 监管配置
        let cloud: [String: Any] = [
            "SkipSetup": C.skipSetupList(),
            "CloudConfigurationUIComplete": true,
            "IsSupervised": true,
            "OrganizationName": org,
        ]
        let (cOk, cMsg) = writePlist(C.cloudConfigPath, cloud)
        log.append((cOk ? "✓" : "✗") + " 监管配置: " + cMsg)

        // 3. 读回验证
        var verified = false
        if let back = readPlist(C.cloudConfigPath),
           let v = back["IsSupervised"] as? Bool, v == true {
            let n = (back["SkipSetup"] as? [String])?.count ?? 0
            log.append("✓ 验证通过: IsSupervised=true, SkipSetup=\(n)项")
            verified = true
        } else {
            log.append("✗ 读回校验失败")
        }

        return Result(ok: bOk && cOk && verified, log: log)
    }

    // MARK: - step5 抹除监管

    static func disable() -> Result {
        var log: [String] = []

        var cloud = readPlist(C.cloudConfigPath) ?? [:]
        if cloud.isEmpty {
            // 文件不存在则创建最小配置
            cloud = [
                "SkipSetup": C.skipSetupList(),
                "CloudConfigurationUIComplete": true,
            ]
        }
        cloud["IsSupervised"] = false

        let (ok, msg) = writePlist(C.cloudConfigPath, cloud)
        log.append((ok ? "✓" : "✗") + " 抹除监管: " + msg)

        if let back = readPlist(C.cloudConfigPath),
           let v = back["IsSupervised"] as? Bool, v == false {
            log.append("✓ 验证通过: IsSupervised=false")
            return Result(ok: ok, log: log)
        }
        log.append("✗ 验证失败")
        return Result(ok: false, log: log)
    }
}
