import Foundation
import Darwin

final class NetworkMonitor: @unchecked Sendable {
    private var lastBytesIn: UInt64 = 0
    private var lastBytesOut: UInt64 = 0
    private var lastSampleTime: Date?

    func sample() -> NetworkMetrics {
        var metrics = NetworkMetrics()
        var ifaddrPtr: UnsafeMutablePointer<ifaddrs>?
        guard getifaddrs(&ifaddrPtr) == 0, let firstAddr = ifaddrPtr else {
            return metrics
        }
        defer { freeifaddrs(ifaddrPtr) }

        var totalIn: UInt64 = 0
        var totalOut: UInt64 = 0
        var activeName = "—"
        var activeIP = "—"

        var ptr: UnsafeMutablePointer<ifaddrs>? = firstAddr
        while let current = ptr {
            let flags = Int32(current.pointee.ifa_flags)
            let isUp = (flags & IFF_UP) != 0
            let isRunning = (flags & IFF_RUNNING) != 0
            let isLoopback = (flags & IFF_LOOPBACK) != 0

            if isUp && isRunning && !isLoopback, let addr = current.pointee.ifa_addr {
                let name = String(cString: current.pointee.ifa_name)
                let family = addr.pointee.sa_family

                if family == UInt8(AF_LINK), name.hasPrefix("en"), let data = current.pointee.ifa_data {
                    let networkData = data.assumingMemoryBound(to: if_data.self).pointee
                    totalIn &+= UInt64(networkData.ifi_ibytes)
                    totalOut &+= UInt64(networkData.ifi_obytes)
                } else if family == UInt8(AF_INET), name.hasPrefix("en") {
                    var hostname = [CChar](repeating: 0, count: Int(NI_MAXHOST))
                    if getnameinfo(
                        addr,
                        socklen_t(addr.pointee.sa_len),
                        &hostname,
                        socklen_t(hostname.count),
                        nil,
                        0,
                        NI_NUMERICHOST
                    ) == 0 {
                        let ip = String(cString: hostname)
                        if activeIP == "—" || name == "en0" {
                            activeIP = ip
                            activeName = name == "en0" ? "Wi-Fi (en0)" : name
                        }
                    }
                }
            }
            ptr = current.pointee.ifa_next
        }

        let now = Date()
        if let prevTime = lastSampleTime {
            let dt = now.timeIntervalSince(prevTime)
            if dt > 0.1 {
                if totalIn >= lastBytesIn {
                    metrics.downloadBytesPerSec = Double(totalIn - lastBytesIn) / dt
                }
                if totalOut >= lastBytesOut {
                    metrics.uploadBytesPerSec = Double(totalOut - lastBytesOut) / dt
                }
            }
        }

        lastBytesIn = totalIn
        lastBytesOut = totalOut
        lastSampleTime = now

        metrics.activeInterface = activeName
        metrics.localIP = activeIP
        metrics.totalDownloadedBytes = totalIn
        metrics.totalUploadedBytes = totalOut
        return metrics
    }
}
