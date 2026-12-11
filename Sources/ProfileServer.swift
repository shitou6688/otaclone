//
//  ProfileServer.swift
//  step2: 本地 HTTP 服务，提供内嵌描述文件（等价 OTAHTTPServer）
//

import Foundation
import Network

final class ProfileServer {

    private var listener: NWListener?
    private(set) var port: UInt16 = 0
    private var body: Data = Data()
    private var contentType = "application/x-apple-aspen-config"

    /// 启动本地服务，返回可访问 URL
    func start(profileData: Data, preferredPort: UInt16 = 8080) -> URL? {
        body = profileData

        for tryPort in [preferredPort, 8081, 8082, 18080] {
            if let url = tryListen(port: tryPort) {
                return url
            }
        }
        return nil
    }

    private func tryListen(port: UInt16) -> URL? {
        do {
            let params = NWParameters.tcp
            params.allowLocalEndpointReuse = true
            guard let p = NWEndpoint.Port(rawValue: port) else { return nil }
            let l = try NWListener(using: params, on: p)

            var ready = false
            let sem = DispatchSemaphore(value: 0)

            l.stateUpdateHandler = { state in
                switch state {
                case .ready:
                    ready = true
                    sem.signal()
                case .failed, .cancelled:
                    sem.signal()
                default:
                    break
                }
            }

            l.newConnectionHandler = { [weak self] conn in
                self?.handle(conn)
            }

            l.start(queue: .global())
            _ = sem.wait(timeout: .now() + 2)

            if ready {
                listener = l
                self.port = port
                return URL(string: "http://127.0.0.1:\(port)/profile.mobileconfig")
            } else {
                l.cancel()
            }
        } catch {
            return nil
        }
        return nil
    }

    private func handle(_ conn: NWConnection) {
        conn.start(queue: .global())
        conn.receive(minimumIncompleteLength: 1, maximumLength: 8192) { [weak self] data, _, _, _ in
            guard let self = self else { return }
            let header = "HTTP/1.1 200 OK\r\n" +
                "Content-Type: \(self.contentType)\r\n" +
                "Content-Length: \(self.body.count)\r\n" +
                "Content-Disposition: attachment; filename=\"profile.mobileconfig\"\r\n" +
                "Connection: close\r\n\r\n"
            var resp = Data(header.utf8)
            resp.append(self.body)
            conn.send(content: resp, completion: .contentProcessed { _ in
                conn.cancel()
            })
        }
    }

    func stop() {
        listener?.cancel()
        listener = nil
    }
}
