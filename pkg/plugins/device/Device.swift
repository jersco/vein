import Network
import UIKit
#if targetEnvironment(macCatalyst)
import IOKit.ps
#endif

final class DevicePlugin: Plugin, DeviceCalls {
    func about() async throws -> DeviceEvent {
        let process = ProcessInfo.processInfo
        #if targetEnvironment(macCatalyst)
        // UIKit calls every Mac an iPad.
        let v = process.operatingSystemVersion
        let machine = Self.model, tablet = false, os = "macOS \(v.majorVersion).\(v.minorVersion)" + (v.patchVersion > 0 ? ".\(v.patchVersion)" : "")
        #else
        var system = utsname()
        uname(&system)
        let machine = withUnsafeBytes(of: &system.machine) { String(decoding: $0.prefix { $0 != 0 }, as: UTF8.self) }
        let tablet = UIDevice.current.userInterfaceIdiom == .pad
        let os = "\(UIDevice.current.systemName) \(UIDevice.current.systemVersion)"
        #endif
        return .about(DeviceAbout(
            maker: "Apple", modelId: process.environment["SIMULATOR_MODEL_IDENTIFIER"] ?? machine, system: os, tablet: tablet,
            simulator: process.environment["SIMULATOR_MODEL_IDENTIFIER"] != nil, memory: Int(process.physicalMemory),
            cores: process.processorCount))
    }

    func networkAddress() async throws -> DeviceEvent { .networkAddress(Self.myAddress) }

    func battery(answers: Answers<DeviceEvent>) async throws {
        let center = NotificationCenter.default
        UIDevice.current.isBatteryMonitoringEnabled = true
        let send = {
            answers.send(.battery(level: Self.level, charging: [.charging, .full].contains(UIDevice.current.batteryState), lowPower: ProcessInfo.processInfo.isLowPowerModeEnabled))
        }
        let watching = [UIDevice.batteryLevelDidChangeNotification, UIDevice.batteryStateDidChangeNotification, .NSProcessInfoPowerStateDidChange]
            .map { center.addObserver(forName: $0, object: nil, queue: .main) { _ in MainActor.assumeIsolated(send) } }
        answers.onStop { watching.forEach(center.removeObserver) }
        send()
    }

    func network(answers: Answers<DeviceEvent>) async throws {
        let monitor = NWPathMonitor()
        monitor.pathUpdateHandler = { path in
            let kind = [(NWInterface.InterfaceType.wifi, "wifi"), (.cellular, "cellular"), (.wiredEthernet, "wired")].first { path.usesInterfaceType($0.0) }?.1
            MainActor.assumeIsolated {
                answers.send(.network(online: path.status == .satisfied, kind: path.status == .satisfied ? kind ?? "other" : "none", expensive: path.isExpensive))
            }
        }
        answers.onStop { monitor.cancel() }
        monitor.start(queue: .main)
    }

    /// The IPv4 address on Wi-Fi or a cable, else on the mobile network.
    private static var myAddress: String {
        var first: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&first) == 0 else { return "" }
        defer { freeifaddrs(first) }
        var found: [String: String] = [:]
        for entry in sequence(first: first, next: { $0?.pointee.ifa_next }) {
            guard let entry, let at = entry.pointee.ifa_addr, at.pointee.sa_family == UInt8(AF_INET) else { continue }
            var host = [CChar](repeating: 0, count: Int(NI_MAXHOST))
            guard getnameinfo(at, socklen_t(at.pointee.sa_len), &host, socklen_t(host.count), nil, 0, NI_NUMERICHOST) == 0 else { continue }
            found[String(cString: entry.pointee.ifa_name)] = String(decoding: host.prefix { $0 != 0 }.map { UInt8(bitPattern: $0) }, as: UTF8.self)
        }
        return ["en0", "en1", "pdp_ip0"].compactMap { found[$0] }.first ?? ""
    }
    #if targetEnvironment(macCatalyst)
    private static var model: String {
        var size = 0
        sysctlbyname("hw.model", nil, &size, nil, 0)
        var name = [UInt8](repeating: 0, count: size)
        sysctlbyname("hw.model", &name, &size, nil, 0)
        return String(decoding: name.prefix { $0 != 0 }, as: UTF8.self)
    }
    /// UIKit has been seen to give a wrong level on a Mac. Below 0 without a battery.
    private static var level: Double {
        let info = IOPSCopyPowerSourcesInfo().takeRetainedValue()
        for source in IOPSCopyPowerSourcesList(info).takeRetainedValue() as [CFTypeRef] {
            guard let about = IOPSGetPowerSourceDescription(info, source)?.takeUnretainedValue() as? [String: Any], about[kIOPSTypeKey] as? String == kIOPSInternalBatteryType,
                  let now = about[kIOPSCurrentCapacityKey] as? Double, let most = about[kIOPSMaxCapacityKey] as? Double, most > 0 else { continue }
            return now / most
        }
        return -1
    }
    #else
    private static var level: Double { Double(UIDevice.current.batteryLevel) }
    #endif
}
