//
//  AssetCatalog.swift
//  查询 Apple 公开 OTA 资产清单
//

import Foundation
import Darwin

struct AssetEntry {
    var osVersion: String      // 原始值，如 9.9.18.7.12
    var realVersion: String    // 转换后，如 18.7.12
    var build: String
    var assetType: String
    var devices: [String]
    var models: [String]
    var downloadSize: Int64
    var baseURL: String
    var relativePath: String
    var releaseType: String
    var trainName: String

    var fullURL: String { baseURL + relativePath }
}

enum AssetCatalog {

    /// 9.9.X.Y.Z -> X.Y.Z
    static func toRealVersion(_ raw: String) -> String {
        let parts = raw.split(separator: ".")
        if parts.count >= 5 && parts[0] == "9" && parts[1] == "9" {
            return parts[2...].joined(separator: ".")
        }
        return raw
    }

    /// 下载并解析公开清单
    static func fetch(completion: @escaping ([AssetEntry], String?) -> Void) {
        guard let url = URL(string: C.publicCatalog) else {
            completion([], "URL 无效")
            return
        }

        var req = URLRequest(url: url)
        req.timeoutInterval = 90
        req.setValue("MobileAsset/1.0", forHTTPHeaderField: "User-Agent")

        URLSession.shared.dataTask(with: req) { data, resp, err in
            if let err = err {
                completion([], "下载失败: \(err.localizedDescription)")
                return
            }
            guard let data = data else {
                completion([], "无数据")
                return
            }
            guard let plist = try? PropertyListSerialization.propertyList(
                from: data, options: [], format: nil) as? [String: Any],
                let assets = plist["Assets"] as? [[String: Any]] else {
                completion([], "解析失败")
                return
            }

            var out: [AssetEntry] = []
            for a in assets {
                let raw = a["OSVersion"] as? String ?? ""
                out.append(AssetEntry(
                    osVersion: raw,
                    realVersion: toRealVersion(raw),
                    build: a["Build"] as? String ?? "",
                    assetType: a["AssetType"] as? String ?? "",
                    devices: a["SupportedDevices"] as? [String] ?? [],
                    models: a["SupportedDeviceModels"] as? [String] ?? [],
                    downloadSize: (a["_DownloadSize"] as? NSNumber)?.int64Value ?? 0,
                    baseURL: a["__BaseURL"] as? String ?? "",
                    relativePath: a["__RelativePath"] as? String ?? "",
                    releaseType: a["ReleaseType"] as? String ?? "",
                    trainName: a["TrainName"] as? String ?? ""
                ))
            }
            completion(out, nil)
        }.resume()
    }

    /// 按设备型号筛选
    static func filter(_ list: [AssetEntry], device: String) -> [AssetEntry] {
        return list.filter { $0.devices.contains(device) }
    }

    /// 本机型号（PublicType，如 iPhone14,6）
    static func deviceModel() -> String {
        var sysinfo = utsname()
        uname(&sysinfo)
        // 更可靠的方式：通过 sysctl hw.machine 或读取 MobileGestalt
        // 这里用 hw.model
        var size = 0
        sysctlbyname("hw.model", nil, &size, nil, 0)
        var model = [CChar](repeating: 0, count: size)
        sysctlbyname("hw.model", &model, &size, nil, 0)
        let hwModel = String(cString: model)  // 如 D49AP

        // hw.model 是 boardconfig，映射到 ProductType 需要查表
        // 简化：直接返回 boardconfig，UI 里提示用户手动确认
        return hwModel
    }
}
