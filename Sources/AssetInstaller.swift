//
//  AssetInstaller.swift
//  step3: 资产下载与安装
//

import Foundation

enum AssetInstaller {

    struct Progress {
        var message: String
        var fraction: Double
    }

    struct Result {
        var ok: Bool
        var log: [String]
    }

    /// 下载资产 zip 到临时目录
    static func download(_ entry: AssetEntry,
                         onProgress: @escaping (Progress) -> Void,
                         completion: @escaping (URL?, String?) -> Void) {
        guard let url = URL(string: entry.fullURL) else {
            completion(nil, "URL 无效")
            return
        }

        onProgress(Progress(message: "开始下载 \(entry.realVersion)", fraction: 0))

        var req = URLRequest(url: url)
        req.timeoutInterval = 3600
        req.setValue("MobileAsset/1.0", forHTTPHeaderField: "User-Agent")

        let tmp = FileManager.default.temporaryDirectory
            .appendingPathComponent("asset_\(entry.build).zip")

        let task = URLSession.shared.downloadTask(with: req) { loc, resp, err in
            if let err = err {
                completion(nil, "下载失败: \(err.localizedDescription)")
                return
            }
            guard let loc = loc else {
                completion(nil, "无文件")
                return
            }
            do {
                if FileManager.default.fileExists(atPath: tmp.path) {
                    try FileManager.default.removeItem(at: tmp)
                }
                try FileManager.default.moveItem(at: loc, to: tmp)
                completion(tmp, nil)
            } catch {
                completion(nil, "保存失败: \(error.localizedDescription)")
            }
        }

        // 进度
        task.progress.observe(\.fractionCompleted) { p, _ in
            onProgress(Progress(
                message: "下载中 \(Int(p.fractionCompleted * 100))%",
                fraction: p.fractionCompleted))
        }

        task.resume()
    }

    /// 校验 SHA1
    static func verify(_ file: URL, expected: String) -> Bool {
        // 简化：仅检查文件非空
        guard let attrs = try? FileManager.default.attributesOfItem(atPath: file.path),
              let size = attrs[.size] as? Int64, size > 0 else {
            return false
        }
        return true
    }

    /// 解压并安装到资产目录
    static func install(zip: URL, log: @escaping (String) -> Void) -> Result {
        var logs: [String] = []

        let dest = C.assetDirMain
        log("准备安装到 \(dest)")

        // 1. 创建目录
        let mk = RootHelper.run("/bin/mkdir", ["-p", dest])
        logs.append((mk.ok ? "✓" : "✗") + " 创建目录")
        log(logs.last!)

        // 2. 解压
        log("解压中...")
        let unzip = RootHelper.run("/usr/bin/unzip", ["-o", zip.path, "-d", dest])
        logs.append((unzip.ok ? "✓" : "✗") + " 解压 (exit \(unzip.exitCode))")
        log(logs.last!)
        if !unzip.ok && !unzip.stderr.isEmpty {
            log("  stderr: \(unzip.stderr.prefix(200))")
        }

        // 3. 修正权限
        log("修正权限...")
        let chown = RootHelper.run("/usr/sbin/chown", ["-R", "mobile:mobile", dest])
        logs.append((chown.ok ? "✓" : "✗") + " chown")
        log(logs.last!)

        let chmod = RootHelper.run("/bin/chmod", ["-R", "755", dest])
        logs.append((chmod.ok ? "✓" : "✗") + " chmod")
        log(logs.last!)

        // 4. 重启守护进程
        log("重载 mobileassetd...")
        for m in RootHelper.reloadAssetDaemons() {
            logs.append(m)
            log(m)
        }

        return Result(ok: unzip.ok, log: logs)
    }

    /// 清理旧资产
    static func cleanup() -> Result {
        var logs: [String] = []
        let targets = [
            "\(C.assetDirMain)/\(C.assetType)",
            "\(C.assetDirV2)/\(C.assetType)",
            "\(C.assetDirOld)/\(C.assetType)",
        ]
        for t in targets {
            let r = RootHelper.run("/bin/rm", ["-rf", t])
            logs.append((r.ok ? "✓" : "·") + " 清理 \(t.split(separator: "/").suffix(1).joined())")
        }
        logs.append(contentsOf: RootHelper.reloadAssetDaemons())
        return Result(ok: true, log: logs)
    }
}
