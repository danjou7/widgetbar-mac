import Foundation
import Darwin

final class CPUMemoryMonitor: @unchecked Sendable {
    private var prevCPUInfo: processor_info_array_t?
    private var prevCPUInfoCount: mach_msg_type_number_t = 0
    private var numCPUs: natural_t = 0

    deinit {
        if let prev = prevCPUInfo {
            let size = vm_size_t(MemoryLayout<integer_t>.stride * Int(prevCPUInfoCount))
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: prev), size)
        }
    }

    func sampleCPU() -> CPUMetrics {
        var metrics = CPUMetrics()

        // Load averages
        var loadAvg = [Double](repeating: 0, count: 3)
        if getloadavg(&loadAvg, 3) == 3 {
            metrics.loadAverage = (loadAvg[0], loadAvg[1], loadAvg[2])
        }

        var cpuInfo: processor_info_array_t?
        var numCPUInfo: mach_msg_type_number_t = 0
        var numCPUsLocal: natural_t = 0

        let result = host_processor_info(
            mach_host_self(),
            PROCESSOR_CPU_LOAD_INFO,
            &numCPUsLocal,
            &cpuInfo,
            &numCPUInfo
        )

        guard result == KERN_SUCCESS, let currentInfo = cpuInfo else {
            return metrics
        }

        metrics.coreCount = Int(numCPUsLocal)

        if let prevInfo = prevCPUInfo, prevCPUInfoCount == numCPUInfo {
            var totalUser: Double = 0
            var totalSystem: Double = 0
            var totalIdle: Double = 0

            for i in 0..<Int(numCPUsLocal) {
                let offset = Int(CPU_STATE_MAX) * i
                let userDiff = Double(currentInfo[offset + Int(CPU_STATE_USER)] - prevInfo[offset + Int(CPU_STATE_USER)])
                let niceDiff = Double(currentInfo[offset + Int(CPU_STATE_NICE)] - prevInfo[offset + Int(CPU_STATE_NICE)])
                let sysDiff  = Double(currentInfo[offset + Int(CPU_STATE_SYSTEM)] - prevInfo[offset + Int(CPU_STATE_SYSTEM)])
                let idleDiff = Double(currentInfo[offset + Int(CPU_STATE_IDLE)] - prevInfo[offset + Int(CPU_STATE_IDLE)])

                totalUser += max(0, userDiff + niceDiff)
                totalSystem += max(0, sysDiff)
                totalIdle += max(0, idleDiff)
            }

            let totalTicks = totalUser + totalSystem + totalIdle
            if totalTicks > 0 {
                metrics.userUsage = (totalUser / totalTicks) * 100.0
                metrics.systemUsage = (totalSystem / totalTicks) * 100.0
                metrics.idleUsage = (totalIdle / totalTicks) * 100.0
                metrics.totalUsage = min(100.0, metrics.userUsage + metrics.systemUsage)
            }
        }

        // Release old buffer and store current
        if let prev = prevCPUInfo {
            let prevSize = vm_size_t(MemoryLayout<integer_t>.stride * Int(prevCPUInfoCount))
            vm_deallocate(mach_task_self_, vm_address_t(bitPattern: prev), prevSize)
        }
        prevCPUInfo = currentInfo
        prevCPUInfoCount = numCPUInfo
        numCPUs = numCPUsLocal

        return metrics
    }

    func sampleMemory() -> MemoryMetrics {
        var metrics = MemoryMetrics()
        let totalRAM = ProcessInfo.processInfo.physicalMemory
        metrics.totalBytes = totalRAM

        var pageSize: vm_size_t = 0
        host_page_size(mach_host_self(), &pageSize)
        let pageBytes = UInt64(pageSize)

        var vmStats = vm_statistics64()
        var count = mach_msg_type_number_t(MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride)

        let kr = withUnsafeMutablePointer(to: &vmStats) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, intPtr, &count)
            }
        }

        guard kr == KERN_SUCCESS else { return metrics }

        // Match macOS Activity Monitor calculation:
        // App Memory = internal - purgeable
        // Wired = wire_count
        // Compressed = compressor_page_count
        let internalPages = UInt64(vmStats.internal_page_count)
        let purgeablePages = UInt64(vmStats.purgeable_count)
        let appPages = internalPages > purgeablePages ? (internalPages - purgeablePages) : internalPages
        let wiredPages = UInt64(vmStats.wire_count)
        let compressedPages = UInt64(vmStats.compressor_page_count)

        let appBytes = appPages * pageBytes
        let wiredBytes = wiredPages * pageBytes
        let compressedBytes = compressedPages * pageBytes
        let usedBytes = min(totalRAM, appBytes + wiredBytes + compressedBytes)

        metrics.appBytes = appBytes
        metrics.wiredBytes = wiredBytes
        metrics.compressedBytes = compressedBytes
        metrics.usedBytes = usedBytes
        metrics.freeBytes = totalRAM > usedBytes ? (totalRAM - usedBytes) : 0

        return metrics
    }
}
