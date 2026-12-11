//
//  RootHelper.swift
//  提权执行（等价 OTARootHelper）
//

import Foundation

enum RootHelper {

    struct ExecResult {
        var exitCode: Int32
        var stdout: String
        var stderr: String
        var ok: Bool { exitCode == 0 }
    }

    /// 执行命令并等待结果
    @discardableResult
    static func run(_ path: String, _ args: [String] = []) -> ExecResult {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: path)
        p.arguments = args

        let outPipe = Pipe()
        let errPipe = Pipe()
        p.standardOutput = outPipe
        p.standardError = errPipe

        do {
            try p.run()
            p.waitUntilExit()
            let outData = outPipe.fileHandleForReading.readDataToEndOfFile()
            let errData = errPipe.fileHandleForReading.readDataToEndOfFile()
            return ExecResult(
                exitCode: p.terminationStatus,
                stdout: String(data: outData, encoding: .utf8) ?? "",
                stderr: String(data: errData, encoding: .utf8) ?? ""
            )
        } catch {
            return ExecResult(exitCode: -1, stdout: "", stderr: error.localizedDescription)
        }
    }

    /// killall 指定进程
    @discardableResult
    static func killall(_ name: String) -> ExecResult {
        return run("/usr/bin/killall", ["-9", name])
    }

    /// 重启关键守护进程（资产生效）
    static func reloadAssetDaemons() -> [String] {
        var log: [String] = []
        for name in ["mobileassetd", "softwareupdated", "softwareupdateservicesd"] {
            let r = killall(name)
            if r.ok {
                log.append("✓ 已重启 \(name)")
            } else {
                // 进程可能不存在，不算失败
                log.append("· \(name) 未运行或已退出 (\(r.exitCode))")
            }
        }
        return log
    }
}
