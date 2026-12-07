import Foundation

struct ThermalSensorReading: Identifiable, Sendable {
    let id: String
    let name: String
    let temperature: Double
    let category: Category

    enum Category: String, Sendable {
        case cpu = "CPU / SoC"
        case gpu = "GPU"
        case battery = "Baterai"
        case storage = "SSD"
        case other = "Lainnya"
    }
}

struct ThermalMetrics: Sendable {
    var socAverage: Double = 0
    var socPeak: Double = 0
    var batteryTemp: Double? = nil
    var ssdTemp: Double? = nil
    var thermalState: ProcessInfo.ThermalState = .nominal
    var sensors: [ThermalSensorReading] = []

    var primaryTemperature: Double {
        if socAverage > 0 { return socAverage }
        if socPeak > 0 { return socPeak }
        return sensors.first?.temperature ?? 0
    }

    var stateLabel: String {
        switch thermalState {
        case .nominal: return "Normal"
        case .fair: return "Hangat"
        case .serious: return "Panas"
        case .critical: return "Kritis"
        @unknown default: return "Normal"
        }
    }
}

struct VolumeInfo: Identifiable, Sendable {
    let id: String
    let name: String
    let mountPath: String
    let totalBytes: Int64
    let availableBytes: Int64
    let isInternal: Bool
    let isRemovable: Bool

    var usedBytes: Int64 {
        max(0, totalBytes - availableBytes)
    }

    var usedRatio: Double {
        guard totalBytes > 0 else { return 0 }
        return Double(usedBytes) / Double(totalBytes)
    }

    var usedPercent: Int {
        Int((usedRatio * 100).rounded())
    }
}

struct CPUMetrics: Sendable {
    var totalUsage: Double = 0      // 0...100
    var userUsage: Double = 0       // 0...100
    var systemUsage: Double = 0     // 0...100
    var idleUsage: Double = 100     // 0...100
    var loadAverage: (Double, Double, Double) = (0, 0, 0)
    var coreCount: Int = ProcessInfo.processInfo.processorCount
}

struct MemoryMetrics: Sendable {
    var totalBytes: UInt64 = ProcessInfo.processInfo.physicalMemory
    var usedBytes: UInt64 = 0
    var appBytes: UInt64 = 0
    var wiredBytes: UInt64 = 0
    var compressedBytes: UInt64 = 0
    var freeBytes: UInt64 = 0

    var usedRatio: Double {
        guard totalBytes > 0 else { return 0 }
        return min(1.0, Double(usedBytes) / Double(totalBytes))
    }

    var usedPercent: Int {
        Int((usedRatio * 100).rounded())
    }

    var pressureLabel: String {
        if usedRatio >= 0.88 { return "Tinggi" }
        if usedRatio >= 0.72 { return "Sedang" }
        return "Normal"
    }
}

struct NetworkMetrics: Sendable {
    var downloadBytesPerSec: Double = 0
    var uploadBytesPerSec: Double = 0
    var activeInterface: String = "—"
    var localIP: String = "—"
    var totalDownloadedBytes: UInt64 = 0
    var totalUploadedBytes: UInt64 = 0
}

struct BatteryMetrics: Sendable {
    var isPresent: Bool = false
    var percentage: Int = 0
    var isCharging: Bool = false
    var isPluggedIn: Bool = false
    var timeRemainingMinutes: Int? = nil
    var cycleCount: Int? = nil
    var healthPercent: Int? = nil
    var temperatureC: Double? = nil
    var wattage: Double? = nil
}

struct Formatters {
    static func bytes(_ value: Int64) -> String {
        let gb = Double(value) / 1_000_000_000.0
        if gb >= 1000 {
            return String(format: "%.2f TB", gb / 1000.0)
        } else if gb >= 100 {
            return String(format: "%.0f GB", gb)
        } else if gb >= 1 {
            return String(format: "%.1f GB", gb)
        } else {
            let mb = Double(value) / 1_000_000.0
            return String(format: "%.0f MB", mb)
        }
    }

    static func ramBytes(_ value: UInt64) -> String {
        let gb = Double(value) / 1_073_741_824.0
        return String(format: "%.1f GB", gb)
    }

    static func compactSpeed(_ bytesPerSec: Double) -> String {
        if bytesPerSec >= 1_000_000_000 {
            return String(format: "%.1fG", bytesPerSec / 1_000_000_000)
        } else if bytesPerSec >= 1_000_000 {
            return String(format: "%.1fM", bytesPerSec / 1_000_000)
        } else if bytesPerSec >= 1_000 {
            return String(format: "%.0fK", bytesPerSec / 1_000)
        } else {
            return "0K"
        }
    }

    static func speed(_ bytesPerSec: Double) -> String {
        if bytesPerSec >= 1_000_000_000 {
            return String(format: "%.2f GB/s", bytesPerSec / 1_000_000_000)
        } else if bytesPerSec >= 1_000_000 {
            return String(format: "%.2f MB/s", bytesPerSec / 1_000_000)
        } else if bytesPerSec >= 1_000 {
            return String(format: "%.1f KB/s", bytesPerSec / 1_000)
        } else {
            return String(format: "%.0f B/s", bytesPerSec)
        }
    }

    static func uptime(_ seconds: TimeInterval) -> String {
        let total = Int(seconds)
        let days = total / 86400
        let hours = (total % 86400) / 3600
        let minutes = (total % 3600) / 60
        if days > 0 {
            return "\(days)h \(hours)j \(minutes)m"
        } else if hours > 0 {
            return "\(hours)j \(minutes)m"
        } else {
            return "\(minutes)m"
        }
    }
}
