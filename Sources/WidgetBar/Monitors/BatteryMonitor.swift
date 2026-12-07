import Foundation
import IOKit
import IOKit.ps

final class BatteryMonitor: Sendable {
    func sample() -> BatteryMetrics {
        var metrics = BatteryMetrics()

        if let snapshot = IOPSCopyPowerSourcesInfo()?.takeRetainedValue(),
           let sources = IOPSCopyPowerSourcesList(snapshot)?.takeRetainedValue() as? [CFTypeRef] {
            for source in sources {
                if let info = IOPSGetPowerSourceDescription(snapshot, source)?.takeUnretainedValue() as? [String: Any] {
                    let type = info[kIOPSTypeKey] as? String
                    if type == kIOPSInternalBatteryType {
                        metrics.isPresent = true
                        let current = info[kIOPSCurrentCapacityKey] as? Int ?? 0
                        let maxCap = info[kIOPSMaxCapacityKey] as? Int ?? 100
                        metrics.percentage = maxCap > 0 ? Int((Double(current) / Double(maxCap) * 100).rounded()) : current
                        metrics.isCharging = (info[kIOPSIsChargingKey] as? Bool) ?? false
                        let powerState = info[kIOPSPowerSourceStateKey] as? String
                        metrics.isPluggedIn = (powerState == kIOPSACPowerValue)

                        if metrics.isCharging, let ttf = info[kIOPSTimeToFullChargeKey] as? Int, ttf > 0 {
                            metrics.timeRemainingMinutes = ttf
                        } else if !metrics.isPluggedIn, let tte = info[kIOPSTimeToEmptyKey] as? Int, tte > 0 {
                            metrics.timeRemainingMinutes = tte
                        }
                        break
                    }
                }
            }
        }

        // Read deeper AppleSmartBattery properties (CycleCount, Health, Temp, Wattage)
        let service = IOServiceGetMatchingService(kIOMainPortDefault, IOServiceMatching("AppleSmartBattery"))
        if service != 0 {
            defer { IOObjectRelease(service) }
            var propsRef: Unmanaged<CFMutableDictionary>?
            if IORegistryEntryCreateCFProperties(service, &propsRef, kCFAllocatorDefault, 0) == KERN_SUCCESS,
               let props = propsRef?.takeRetainedValue() as? [String: Any] {
                metrics.isPresent = true

                if let cycles = props["CycleCount"] as? Int {
                    metrics.cycleCount = cycles
                }

                if let rawMax = props["AppleRawMaxCapacity"] as? Double,
                   let designCap = props["DesignCapacity"] as? Double,
                   designCap > 0 {
                    metrics.healthPercent = min(100, Int((rawMax / designCap * 100.0).rounded()))
                } else if let maxCap = props["MaxCapacity"] as? Double,
                          let designCap = props["DesignCapacity"] as? Double,
                          designCap > 0, maxCap > 100 {
                    metrics.healthPercent = min(100, Int((maxCap / designCap * 100.0).rounded()))
                }

                if let tempRaw = props["Temperature"] as? Double, tempRaw > 0 {
                    // AppleSmartBattery reports temperature in centi-degrees Celsius (e.g. 3420 = 34.20°C)
                    metrics.temperatureC = tempRaw / 100.0
                }

                if let voltageMv = props["Voltage"] as? Double,
                   let amperageMa = props["InstantAmperage"] as? Int {
                    // InstantAmperage can be signed 64-bit; convert to Watts
                    let watts = (voltageMv / 1000.0) * (Double(amperageMa) / 1000.0)
                    if abs(watts) < 200 {
                        metrics.wattage = watts
                    }
                }
            }
        }

        return metrics
    }
}
