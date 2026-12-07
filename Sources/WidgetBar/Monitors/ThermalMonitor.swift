import Foundation
import IOKit

final class ThermalMonitor: @unchecked Sendable {
    private typealias IOHIDEventSystemClientRef = OpaquePointer
    private typealias IOHIDServiceClientRef = OpaquePointer
    private typealias IOHIDEventRef = OpaquePointer

    private typealias CreateClientFn = @convention(c) (CFAllocator?) -> IOHIDEventSystemClientRef?
    private typealias SetMatchingFn = @convention(c) (IOHIDEventSystemClientRef, CFDictionary) -> Void
    private typealias CopyServicesFn = @convention(c) (IOHIDEventSystemClientRef) -> CFArray?
    private typealias CopyPropertyFn = @convention(c) (IOHIDServiceClientRef, CFString) -> CFTypeRef?
    private typealias CopyEventFn = @convention(c) (IOHIDServiceClientRef, Int64, Int32, Int64) -> IOHIDEventRef?
    private typealias GetFloatValueFn = @convention(c) (IOHIDEventRef, Int32) -> Double

    private var handle: UnsafeMutableRawPointer?
    private var client: IOHIDEventSystemClientRef?

    private var copyServices: CopyServicesFn?
    private var copyProperty: CopyPropertyFn?
    private var copyEvent: CopyEventFn?
    private var getFloatValue: GetFloatValueFn?

    init() {
        guard let h = dlopen("/System/Library/Frameworks/IOKit.framework/IOKit", RTLD_NOW) else {
            return
        }
        self.handle = h

        guard
            let createSym = dlsym(h, "IOHIDEventSystemClientCreate"),
            let matchSym = dlsym(h, "IOHIDEventSystemClientSetMatching"),
            let servicesSym = dlsym(h, "IOHIDEventSystemClientCopyServices"),
            let propSym = dlsym(h, "IOHIDServiceClientCopyProperty"),
            let eventSym = dlsym(h, "IOHIDServiceClientCopyEvent"),
            let valSym = dlsym(h, "IOHIDEventGetFloatValue")
        else {
            return
        }

        let createClient = unsafeBitCast(createSym, to: CreateClientFn.self)
        let setMatching = unsafeBitCast(matchSym, to: SetMatchingFn.self)
        self.copyServices = unsafeBitCast(servicesSym, to: CopyServicesFn.self)
        self.copyProperty = unsafeBitCast(propSym, to: CopyPropertyFn.self)
        self.copyEvent = unsafeBitCast(eventSym, to: CopyEventFn.self)
        self.getFloatValue = unsafeBitCast(valSym, to: GetFloatValueFn.self)

        if let c = createClient(kCFAllocatorDefault) {
            let matching: [String: Any] = [
                "PrimaryUsagePage": 0xFF00,
                "PrimaryUsage": 5
            ]
            setMatching(c, matching as CFDictionary)
            self.client = c
        }
    }

    func sample() -> ThermalMetrics {
        var metrics = ThermalMetrics()
        metrics.thermalState = ProcessInfo.processInfo.thermalState

        guard
            let client,
            let copyServices,
            let copyProperty,
            let copyEvent,
            let getFloatValue,
            let services = copyServices(client) as? [AnyObject]
        else {
            return metrics
        }

        var readings: [ThermalSensorReading] = []
        var socTemps: [Double] = []
        var batteryTemps: [Double] = []
        var ssdTemps: [Double] = []
        var seenNames: [String: Int] = [:]

        for serviceObj in services {
            let svcRef = IOHIDServiceClientRef(Unmanaged.passUnretained(serviceObj).toOpaque())
            let rawName = (copyProperty(svcRef, "Product" as CFString) as? String) ?? "Sensor"

            // Event type 15 = kIOHIDEventTypeTemperature
            guard let event = copyEvent(svcRef, 15, 0, 0) else { continue }
            let temp = getFloatValue(event, 15 << 16)
            // Release CF object returned by CopyEvent
            Unmanaged<AnyObject>.fromOpaque(UnsafeRawPointer(event)).release()

            guard temp.isFinite, temp > 10.0, temp < 125.0 else { continue }

            let lower = rawName.lowercased()
            let category: ThermalSensorReading.Category
            if lower.contains("battery") || lower.contains("gas gauge") {
                category = .battery
                batteryTemps.append(temp)
            } else if lower.contains("nand") || lower.contains("ssd") || lower.contains("drive") {
                category = .storage
                ssdTemps.append(temp)
            } else if lower.contains("gpu") {
                category = .gpu
                socTemps.append(temp)
            } else if lower.contains("tdie") || lower.contains("soc") || lower.contains("eacc") || lower.contains("pacc") || lower.contains("cpu") {
                category = .cpu
                socTemps.append(temp)
            } else {
                category = .other
            }

            let count = (seenNames[rawName] ?? 0) + 1
            seenNames[rawName] = count
            let uniqueID = count == 1 ? rawName : "\(rawName)-\(count)"

            readings.append(ThermalSensorReading(
                id: uniqueID,
                name: rawName,
                temperature: temp,
                category: category
            ))
        }

        readings.sort { $0.temperature > $1.temperature }
        metrics.sensors = readings

        if !socTemps.isEmpty {
            metrics.socAverage = socTemps.reduce(0, +) / Double(socTemps.count)
            metrics.socPeak = socTemps.max() ?? 0
        } else if !readings.isEmpty {
            metrics.socAverage = readings.map(\.temperature).reduce(0, +) / Double(readings.count)
            metrics.socPeak = readings.first?.temperature ?? 0
        }

        if !batteryTemps.isEmpty {
            metrics.batteryTemp = batteryTemps.reduce(0, +) / Double(batteryTemps.count)
        }
        if !ssdTemps.isEmpty {
            metrics.ssdTemp = ssdTemps.max()
        }

        return metrics
    }
}
