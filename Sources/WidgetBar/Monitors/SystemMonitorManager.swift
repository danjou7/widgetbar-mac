import Foundation
import Combine
import ServiceManagement
import AppKit

@MainActor
final class SystemMonitorManager: ObservableObject {
    // Live metrics
    @Published var thermal = ThermalMetrics()
    @Published var volumes: [VolumeInfo] = []
    @Published var cpu = CPUMetrics()
    @Published var memory = MemoryMetrics()
    @Published var network = NetworkMetrics()
    @Published var battery = BatteryMetrics()
    @Published var uptime: TimeInterval = ProcessInfo.processInfo.systemUptime

    // Sparkline histories (last 30 samples)
    @Published var tempHistory: [Double] = []
    @Published var cpuHistory: [Double] = []
    @Published var ramHistory: [Double] = []

    // Device info (static)
    let macModel: String
    let osVersion: String
    let chipInfo: String

    // Menu bar visibility preferences (persisted in UserDefaults)
    @Published var showTempInBar: Bool {
        didSet { UserDefaults.standard.set(showTempInBar, forKey: "showTempInBar") }
    }
    @Published var showStorageInBar: Bool {
        didSet { UserDefaults.standard.set(showStorageInBar, forKey: "showStorageInBar") }
    }
    @Published var showCPUInBar: Bool {
        didSet { UserDefaults.standard.set(showCPUInBar, forKey: "showCPUInBar") }
    }
    @Published var showRAMInBar: Bool {
        didSet { UserDefaults.standard.set(showRAMInBar, forKey: "showRAMInBar") }
    }
    @Published var showNetworkInBar: Bool {
        didSet { UserDefaults.standard.set(showNetworkInBar, forKey: "showNetworkInBar") }
    }
    @Published var showBatteryInBar: Bool {
        didSet { UserDefaults.standard.set(showBatteryInBar, forKey: "showBatteryInBar") }
    }
    @Published var refreshInterval: Double {
        didSet {
            UserDefaults.standard.set(refreshInterval, forKey: "refreshInterval")
            restartTimer()
        }
    }
    @Published var launchAtLogin: Bool = false

    private let thermalMonitor = ThermalMonitor()
    private let storageMonitor = StorageMonitor()
    private let cpuMemoryMonitor = CPUMemoryMonitor()
    private let networkMonitor = NetworkMonitor()
    private let batteryMonitor = BatteryMonitor()

    private var timer: Timer?
    private let maxHistory = 30
    private var storageTickCounter = 0

    var primaryVolume: VolumeInfo? {
        volumes.first(where: { $0.mountPath == "/" }) ?? volumes.first
    }

    init() {
        let defaults = UserDefaults.standard
        defaults.register(defaults: [
            "showTempInBar": true,
            "showStorageInBar": true,
            "showCPUInBar": true,
            "showRAMInBar": true,
            "showNetworkInBar": false,
            "showBatteryInBar": false,
            "refreshInterval": 2.0
        ])

        self.showTempInBar = defaults.bool(forKey: "showTempInBar")
        self.showStorageInBar = defaults.bool(forKey: "showStorageInBar")
        self.showCPUInBar = defaults.bool(forKey: "showCPUInBar")
        self.showRAMInBar = defaults.bool(forKey: "showRAMInBar")
        self.showNetworkInBar = defaults.bool(forKey: "showNetworkInBar")
        self.showBatteryInBar = defaults.bool(forKey: "showBatteryInBar")
        self.refreshInterval = max(1.0, defaults.double(forKey: "refreshInterval"))

        self.macModel = Self.sysctlString("hw.model") ?? "MacBook"
        self.chipInfo = Self.sysctlString("machdep.cpu.brand_string") ?? "Apple Silicon"
        let ver = ProcessInfo.processInfo.operatingSystemVersion
        self.osVersion = "macOS \(ver.majorVersion).\(ver.minorVersion).\(ver.patchVersion)"

        if #available(macOS 13.0, *) {
            self.launchAtLogin = SMAppService.mainApp.status == .enabled
        }

        // Prime initial samples
        refreshAll(includeStorage: true)
        restartTimer()
    }

    func toggleLaunchAtLogin(_ enabled: Bool) {
        if #available(macOS 13.0, *) {
            do {
                if enabled {
                    try SMAppService.mainApp.register()
                } else {
                    try SMAppService.mainApp.unregister()
                }
                launchAtLogin = SMAppService.mainApp.status == .enabled
            } catch {
                launchAtLogin = SMAppService.mainApp.status == .enabled
            }
        }
    }

    func revealInFinder(path: String) {
        NSWorkspace.shared.selectFile(nil, inFileViewerRootedAtPath: path)
    }

    func ejectVolume(path: String) {
        let url = URL(fileURLWithPath: path)
        try? NSWorkspace.shared.unmountAndEjectDevice(at: url)
        DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) { [weak self] in
            self?.refreshAll(includeStorage: true)
        }
    }

    private func restartTimer() {
        timer?.invalidate()
        timer = Timer.scheduledTimer(withTimeInterval: refreshInterval, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                guard let self else { return }
                self.storageTickCounter += 1
                let pollStorage = (self.storageTickCounter % 5 == 0)
                self.refreshAll(includeStorage: pollStorage)
            }
        }
        if let timer {
            RunLoop.main.add(timer, forMode: .common)
        }
    }

    func refreshAll(includeStorage: Bool = true) {
        let thermalSample = thermalMonitor.sample()
        let cpuSample = cpuMemoryMonitor.sampleCPU()
        let memSample = cpuMemoryMonitor.sampleMemory()
        let netSample = networkMonitor.sample()
        let batSample = batteryMonitor.sample()

        self.thermal = thermalSample
        self.cpu = cpuSample
        self.memory = memSample
        self.network = netSample
        self.battery = batSample
        self.uptime = ProcessInfo.processInfo.systemUptime

        if includeStorage {
            self.volumes = storageMonitor.sample()
        }

        appendHistory(&tempHistory, value: thermalSample.primaryTemperature)
        appendHistory(&cpuHistory, value: cpuSample.totalUsage)
        appendHistory(&ramHistory, value: memSample.usedRatio * 100.0)
    }

    private func appendHistory(_ array: inout [Double], value: Double) {
        array.append(value)
        if array.count > maxHistory {
            array.removeFirst(array.count - maxHistory)
        }
    }

    private static func sysctlString(_ key: String) -> String? {
        var size: Int = 0
        sysctlbyname(key, nil, &size, nil, 0)
        guard size > 0 else { return nil }
        var buffer = [CChar](repeating: 0, count: size)
        sysctlbyname(key, &buffer, &size, nil, 0)
        return String(cString: buffer)
    }
}
