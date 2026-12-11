//
//  ContentView.swift
//  复刻 OTADelay 的四步操作界面
//

import SwiftUI

struct BtnStyle: ButtonStyle {
    var bg: Color
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .foregroundColor(.white)
            .padding(.vertical, 12)
            .frame(maxWidth: .infinity)
            .background(bg.opacity(configuration.isPressed ? 0.65 : 1.0))
            .cornerRadius(9)
    }
}

struct ContentView: View {
    @State private var orgName = "OTA Update"
    @State private var logs: [String] = []
    @State private var busy = false
    @State private var status = "\u{5c31}\u{7eea}"

    // 资产查询
    @State private var assets: [AssetEntry] = []
    @State private var filterDevice = ""

    private let server = ProfileServer()

    var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {

                    // 设备信息
                    card(title: "设备") {
                        VStack(alignment: .leading, spacing: 3) {
                            infoRow("系统", "iOS \(ProcessInfo.processInfo.operatingSystemVersionString)")
                            infoRow("SkipSetup", "\(C.skipSetupList().count) 项")
                            infoRow("目标版本", "\(C.targetVersion) (\(C.targetBuild))")
                            infoRow("延迟天数", "\(C.delayDays) 天")
                            infoRow("Audience", String(C.audience.prefix(18)) + "...")
                        }
                    }

                    // 四步操作
                    card(title: "操作") {
                        VStack(spacing: 9) {
                            Button("① 开启监管") { step1() }
                                .buttonStyle(BtnStyle(bg: Color(red: 0.05, green: 0.39, blue: 0.61)))
                                .disabled(busy)

                            Button("② 安装延迟描述文件") { step2() }
                                .buttonStyle(BtnStyle(bg: Color(red: 0.05, green: 0.39, blue: 0.61)))
                                .disabled(busy)

                            Button("③ 写入 MobileAsset 配置") { step3() }
                                .buttonStyle(BtnStyle(bg: Color(red: 0.42, green: 0.35, blue: 0.80)))
                                .disabled(busy)

                            Button("④ 抹除监管") { step4() }
                                .buttonStyle(BtnStyle(bg: Color(red: 0.70, green: 0.25, blue: 0.0)))
                                .disabled(busy)
                        }
                    }

                    // 资产工具
                    card(title: "OTA 资产") {
                        VStack(spacing: 9) {
                            HStack {
                                Text("型号").font(.system(size: 12))
                                TextField("如 iPhone14,6", text: $filterDevice)
                                    .textFieldStyle(RoundedBorderTextFieldStyle())
                                    .autocapitalization(.none)
                                    .disableAutocorrection(true)
                            }
                            Button("查询 Apple 公开清单") { queryCatalog() }
                                .buttonStyle(BtnStyle(bg: Color(red: 0.20, green: 0.45, blue: 0.30)))
                                .disabled(busy)

                            if !assets.isEmpty {
                                Text("找到 \(assets.count) 条资产")
                                    .font(.system(size: 11))
                                    .foregroundColor(.green)
                                ForEach(assets.prefix(5).indices, id: \.self) { i in
                                    let a = assets[i]
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text("\(a.realVersion) (\(a.build))")
                                            .font(.system(size: 11, weight: .semibold))
                                        Text("\(a.downloadSize / 1024 / 1024) MB  \(a.trainName)")
                                            .font(.system(size: 9))
                                            .foregroundColor(.secondary)
                                    }
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(6)
                                    .background(Color(UIColor.tertiarySystemBackground))
                                    .cornerRadius(5)
                                }
                            }

                            Button("查看描述文件（分享）") { shareProfile() }
                                .buttonStyle(BtnStyle(bg: .gray))
                        }
                    }

                    // 日志
                    card(title: "运行日志") {
                        VStack(alignment: .leading, spacing: 1) {
                            if logs.isEmpty {
                                Text("(无)").font(.system(size: 10)).foregroundColor(.secondary)
                            }
                            ForEach(logs.indices, id: \.self) { i in
                                Text(logs[i])
                                    .font(.system(size: 10, design: .monospaced))
                                    .frame(maxWidth: .infinity, alignment: .leading)
                            }
                        }
                    }

                    if busy {
                        HStack {
                            Spacer()
                            ProgressView()
                            Text(status).font(.system(size: 11)).padding(.leading, 6)
                            Spacer()
                        }
                    }
                }
                .padding(14)
            }
            .navigationBarTitle("OTA 助手", displayMode: .inline)
        }
        .navigationViewStyle(StackNavigationViewStyle())
    }

    // MARK: - UI 组件

    @ViewBuilder
    private func card<Content: View>(title: String,
                                     @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(title)
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(.blue)
            content()
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(Color(UIColor.secondarySystemBackground))
        .cornerRadius(10)
    }

    private func infoRow(_ k: String, _ v: String) -> some View {
        HStack {
            Text(k).font(.system(size: 11)).foregroundColor(.secondary)
            Spacer()
            Text(v).font(.system(size: 11, design: .monospaced))
        }
    }

    private func log(_ s: String) {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss"
        logs.append("\(f.string(from: Date()))  \(s)")
    }

    // MARK: - 四个步骤

    private func step1() {
        busy = true
        log("===== ① 开启监管 =====")
        DispatchQueue.global().async {
            let r = Supervision.enable(org: orgName)
            DispatchQueue.main.async {
                r.log.forEach { self.log($0) }
                self.log(r.ok ? "✓ 监管已开启，请重启设备" : "✗ 开启失败")
                self.busy = false
            }
        }
    }

    private func step2() {
        busy = true
        log("===== ② 安装描述文件 =====")

        let isIPad = UIDevice.current.userInterfaceIdiom == .pad
        guard let data = Profile.bundled(ipad: isIPad) else {
            log("✗ 找不到内置描述文件")
            busy = false
            return
        }
        log("✓ 已加载内置描述文件 (\(data.count) 字节)")

        if let url = Profile.saveToDocuments(data, name: "delay.mobileconfig") {
            log("✓ 已保存: \(url.lastPathComponent)")
        }

        if let serverURL = server.start(profileData: data) {
            log("✓ 本地服务已启动: \(serverURL.absoluteString)")
            DispatchQueue.main.async {
                UIApplication.shared.open(serverURL, options: [:]) { ok in
                    self.log(ok ? "✓ 已打开安装页面" : "✗ 打开失败，请手动到设置安装")
                    self.busy = false
                }
            }
        } else {
            log("✗ 本地服务启动失败")
            busy = false
        }
    }

    private func step3() {
        busy = true
        log("===== ③ 写入 MobileAsset 配置 =====")
        DispatchQueue.global().async {
            let r = MobileAsset.apply()
            DispatchQueue.main.async {
                r.log.forEach { self.log($0) }
                self.log(r.ok ? "✓ 配置已写入，请重启设备" : "✗ 写入失败")
                self.busy = false
            }
        }
    }

    private func step4() {
        busy = true
        log("===== ④ 抹除监管 =====")
        DispatchQueue.global().async {
            let r = Supervision.disable()
            DispatchQueue.main.async {
                r.log.forEach { self.log($0) }
                self.log(r.ok ? "✓ 监管已抹除" : "✗ 抹除失败")
                self.busy = false
            }
        }
    }

    // MARK: - 资产工具

    private func queryCatalog() {
        busy = true
        status = "下载清单中..."
        log("===== 查询 OTA 资产清单 =====")

        AssetCatalog.fetch { list, err in
            DispatchQueue.main.async {
                if let err = err {
                    self.log("✗ \(err)")
                    self.busy = false
                    return
                }
                self.log("✓ 清单共 \(list.count) 条")

                let dev = self.filterDevice.trimmingCharacters(in: .whitespaces)
                var filtered = list
                if !dev.isEmpty {
                    filtered = list.filter { $0.devices.contains(dev) }
                    self.log("  筛选 \(dev): \(filtered.count) 条")
                }

                filtered.sort { $0.realVersion > $1.realVersion }
                self.assets = Array(filtered.prefix(50))

                let vers = Set(list.map { $0.realVersion })
                self.log("  清单内版本数: \(vers.count)")
                self.log("  含 18.7.8: \(vers.contains("18.7.8") ? "是" : "否")")

                self.busy = false
            }
        }
    }

    private func shareProfile() {
        let isIPad = UIDevice.current.userInterfaceIdiom == .pad
        guard let data = Profile.bundled(ipad: isIPad),
              let url = Profile.saveToDocuments(data, name: "delay.mobileconfig") else {
            log("✗ 无法准备描述文件")
            return
        }
        log("✓ 描述文件: \(url.path)")

        let av = UIActivityViewController(activityItems: [url], applicationActivities: nil)
        if let scene = UIApplication.shared.connectedScenes.first as? UIWindowScene,
           let root = scene.windows.first?.rootViewController {
            root.present(av, animated: true)
        }
    }
}

struct ContentView_Previews: PreviewProvider {
    static var previews: some View {
        ContentView()
    }
}
