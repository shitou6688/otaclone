//
//  RootHelper.swift
//  提权执行（iOS 上 Process 不可用，改用 posix_spawn）
//

import Foundation
import Darwin

enum RootHelper {

    struct ExecResult {
        var exitCode: Int32
        var output: String
        var ok: Bool { exitCode == 0 }
    }

    /// 用 posix_spawn 执行命令，捕获 stdout+stderr
    @discardableResult
    static func run(_ path: String, _ args: [String] = []) -> ExecResult {
        // 检查可执行文件是否存在
        guard FileManager.default.fileExists(atPath: path) else {
            return ExecResult(exitCode: -2, output: "文件不存在: \(path)")
        }

        var pipeFds: [Int32] = [0, 0]
        guard pipe(&pipeFds) == 0 else {
            return ExecResult(exitCode: -3, output: "pipe() 失败")
        }

        var fileActions: posix_spawn_file_actions_t?
        posix_spawn_file_actions_init(&fileActions)
        posix_spawn_file_actions_adddup2(&fileActions, pipeFds[1], STDOUT_FILENO)
        posix_spawn_file_actions_adddup2(&fileActions, pipeFds[1], STDERR_FILENO)
        posix_spawn_file_actions_addclose(&fileActions, pipeFds[0])

        // 构造 argv
        var argv: [UnsafeMutablePointer<CChar>?] = []
        argv.append(strdup(path))
        for a in args {
            argv.append(strdup(a))
        }
        argv.append(nil)

        var pid: pid_t = 0
        let spawnResult = posix_spawn(&pid, path, &fileActions, nil, &argv, environ)

        // 释放 strdup
        for p in argv {
            if let p = p { free(p) }
        }
        posix_spawn_file_actions_destroy(&fileActions)
        close(pipeFds[1])

        guard spawnResult == 0 else {
            close(pipeFds[0])
            return ExecResult(exitCode: -4,
                              output: "posix_spawn 失败: \(String(cString: strerror(spawnResult)))")
        }

        // 读取输出
        var output = ""
        let bufSize = 4096
        let buf = UnsafeMutablePointer<UInt8>.allocate(capacity: bufSize)
        defer { buf.deallocate() }

        while true {
            let n = read(pipeFds[0], buf, bufSize)
            if n <= 0 { break }
            if let s = String(bytes: UnsafeBufferPointer(start: buf, count: n),
                              encoding: .utf8) {
                output += s
            }
        }
        close(pipeFds[0])

        // 等待退出
        var status: Int32 = 0
        waitpid(pid, &status, 0)
        let exitCode: Int32 = (status & 0x7f) == 0 ? ((status >> 8) & 0xff) : -1

        return ExecResult(exitCode: exitCode, output: output.trimmingCharacters(in: .whitespacesAndNewlines))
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
                log.append("· \(name) 未运行 (exit \(r.exitCode))")
            }
        }
        return log
    }
}
