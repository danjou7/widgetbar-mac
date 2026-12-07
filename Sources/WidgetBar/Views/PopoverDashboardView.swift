import SwiftUI
import AppKit

struct PopoverDashboardView: View {
    @ObservedObject var monitor: SystemMonitorManager
    @State private var selectedTab: Tab = .overview
    @State private var showAllSensors = false

    enum Tab: String, CaseIterable {
        case overview = "Monitor"
        case settings = "Pengaturan"
    }

    var body: some View {
        VStack(spacing: 0) {
            headerBar
            Divider().opacity(0.4)

            if selectedTab == .overview {
                ScrollView(.vertical, showsIndicators: false) {
                    VStack(spacing: 10) {
                        thermalCard
                        storageCard
                        HStack(spacing: 10) {
                            cpuMiniCard
                            ramMiniCard
                        }
                        networkCard
                        if monitor.battery.isPresent {
                            batteryCard
                        }
                    }
                    .padding(12)
                }
            } else {
                settingsView
            }

            Divider().opacity(0.4)
            footerBar
        }
        .frame(width: 372, height: 540)
        .background(.ultraThinMaterial)
    }

    // MARK: - Header

    private var headerBar: some View {
        HStack(spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                HStack(spacing: 6) {
                    Image(systemName: "laptopcomputer")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(.primary)
                    Text(monitor.chipInfo)
                        .font(.system(size: 12.5, weight: .semibold))
                        .lineLimit(1)
                }
                HStack(spacing: 6) {
                    Text(monitor.osVersion)
                    Text("•")
                    Text("Uptime \(Formatters.uptime(monitor.uptime))")
                }
                .font(.system(size: 10.5))
                .foregroundStyle(.secondary)
                .monospacedDigit()
            }

            Spacer()

            Picker("", selection: $selectedTab) {
                ForEach(Tab.allCases, id: \.self) { tab in
                    Text(tab.rawValue).tag(tab)
                }
            }
            .pickerStyle(.segmented)
            .labelsHidden()
            .frame(width: 142)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
    }

    // MARK: - Thermal Card

    private var thermalCard: some View {
        let primary = monitor.thermal.primaryTemperature
        let tempColor = colorForTemperature(primary)

        return CardContainer {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Label("Temperatur", systemImage: "thermometer.medium")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.primary)
                    Spacer()
                    StatusPill(text: monitor.thermal.stateLabel, color: tempColor)
                }

                HStack(alignment: .lastTextBaseline, spacing: 12) {
                    VStack(alignment: .leading, spacing: 1) {
                        Text(primary > 0 ? String(format: "%.1f°C", primary) : "—")
                            .font(.system(size: 24, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .foregroundStyle(tempColor)
                        Text("SoC / CPU Avg")
                            .font(.system(size: 10))
                            .foregroundStyle(.secondary)
                    }

                    Spacer()

                    SparklineView(
                        values: monitor.tempHistory,
                        minValue: 25,
                        maxValue: 100,
                        color: tempColor
                    )
                    .frame(width: 155, height: 34)
                }

                HStack(spacing: 12) {
                    MetricChip(
                        label: "Peak",
                        value: monitor.thermal.socPeak > 0 ? String(format: "%.1f°C", monitor.thermal.socPeak) : "—"
                    )
                    MetricChip(
                        label: "Baterai",
                        value: monitor.thermal.batteryTemp.map { String(format: "%.1f°C", $0) }
                            ?? monitor.battery.temperatureC.map { String(format: "%.1f°C", $0) }
                            ?? "—"
                    )
                    if let ssd = monitor.thermal.ssdTemp {
                        MetricChip(label: "SSD", value: String(format: "%.1f°C", ssd))
                    } else {
                        MetricChip(label: "Sensor", value: "\(monitor.thermal.sensors.count)")
                    }
                }

                if !monitor.thermal.sensors.isEmpty {
                    Button {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            showAllSensors.toggle()
                        }
                    } label: {
                        HStack(spacing: 4) {
                            Text(showAllSensors ? "Sembunyikan sensor detail" : "Lihat top sensor (\(monitor.thermal.sensors.count))")
                                .font(.system(size: 10.5, weight: .medium))
                            Image(systemName: showAllSensors ? "chevron.up" : "chevron.down")
                                .font(.system(size: 9, weight: .semibold))
                        }
                        .foregroundStyle(.secondary)
                    }
                    .buttonStyle(.plain)

                    if showAllSensors {
                        VStack(spacing: 4) {
                            ForEach(monitor.thermal.sensors.prefix(8)) { sensor in
                                HStack {
                                    Text(sensor.name)
                                        .font(.system(size: 10.5))
                                        .foregroundStyle(.secondary)
                                        .lineLimit(1)
                                    Spacer()
                                    Text(String(format: "%.1f°C", sensor.temperature))
                                        .font(.system(size: 10.5, weight: .medium))
                                        .monospacedDigit()
                                        .foregroundStyle(colorForTemperature(sensor.temperature))
                                }
                            }
                        }
                        .padding(.top, 2)
                    }
                }
            }
        }
    }

    // MARK: - Storage Card

    private var storageCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 9) {
                HStack {
                    Label("Storage", systemImage: "internaldrive")
                        .font(.system(size: 12, weight: .semibold))
                    Spacer()
                    Text("\(monitor.volumes.count) Volume")
                        .font(.system(size: 10.5))
                        .foregroundStyle(.secondary)
                }

                ForEach(monitor.volumes) { vol in
                    let barColor = colorForUsage(vol.usedRatio)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(spacing: 6) {
                            Image(systemName: vol.isInternal ? "internaldrive.fill" : "externaldrive.fill")
                                .font(.system(size: 10.5))
                                .foregroundStyle(vol.isInternal ? .blue : .orange)
                            Text(vol.name)
                                .font(.system(size: 11.5, weight: .medium))
                                .lineLimit(1)

                            Spacer()

                            Text("Tersedia \(Formatters.bytes(vol.availableBytes))")
                                .font(.system(size: 10.5, weight: .semibold))
                                .monospacedDigit()
                                .foregroundStyle(barColor)

                            Button {
                                monitor.revealInFinder(path: vol.mountPath)
                            } label: {
                                Image(systemName: "folder")
                                    .font(.system(size: 10))
                                    .foregroundStyle(.secondary)
                            }
                            .buttonStyle(.plain)
                            .help("Buka di Finder")

                            if !vol.isInternal && vol.mountPath != "/" {
                                Button {
                                    monitor.ejectVolume(path: vol.mountPath)
                                } label: {
                                    Image(systemName: "eject.fill")
                                        .font(.system(size: 9.5))
                                        .foregroundStyle(.secondary)
                                }
                                .buttonStyle(.plain)
                                .help("Eject \(vol.name)")
                            }
                        }

                        GeometryReader { geo in
                            ZStack(alignment: .leading) {
                                Capsule()
                                    .fill(Color.primary.opacity(0.08))
                                Capsule()
                                    .fill(barColor)
                                    .frame(width: max(4, geo.size.width * vol.usedRatio))
                            }
                        }
                        .frame(height: 6)

                        HStack {
                            Text("Terpakai \(Formatters.bytes(vol.usedBytes)) / \(Formatters.bytes(vol.totalBytes))")
                                .font(.system(size: 10))
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                            Spacer()
                            Text("\(vol.usedPercent)%")
                                .font(.system(size: 10, weight: .medium))
                                .foregroundStyle(.secondary)
                                .monospacedDigit()
                        }
                    }
                    if vol.id != monitor.volumes.last?.id {
                        Divider().opacity(0.35)
                    }
                }
            }
        }
    }

    // MARK: - CPU & RAM Cards

    private var cpuMiniCard: some View {
        let color = colorForUsage(monitor.cpu.totalUsage / 100.0)
        return CardContainer {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label("CPU", systemImage: "cpu")
                        .font(.system(size: 11.5, weight: .semibold))
                    Spacer()
                    Text("\(monitor.cpu.coreCount) core")
                        .font(.system(size: 9.5))
                        .foregroundStyle(.secondary)
                }

                Text(String(format: "%.0f%%", monitor.cpu.totalUsage))
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(color)

                SparklineView(
                    values: monitor.cpuHistory,
                    minValue: 0,
                    maxValue: 100,
                    color: color
                )
                .frame(height: 26)

                HStack {
                    Text(String(format: "Usr %.0f%%", monitor.cpu.userUsage))
                    Spacer()
                    Text(String(format: "Sys %.0f%%", monitor.cpu.systemUsage))
                }
                .font(.system(size: 9.5))
                .foregroundStyle(.secondary)
                .monospacedDigit()
            }
        }
    }

    private var ramMiniCard: some View {
        let color = colorForUsage(monitor.memory.usedRatio)
        return CardContainer {
            VStack(alignment: .leading, spacing: 6) {
                HStack {
                    Label("RAM", systemImage: "memorychip")
                        .font(.system(size: 11.5, weight: .semibold))
                    Spacer()
                    StatusPill(text: monitor.memory.pressureLabel, color: color)
                }

                Text("\(monitor.memory.usedPercent)%")
                    .font(.system(size: 20, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(color)

                SparklineView(
                    values: monitor.ramHistory,
                    minValue: 0,
                    maxValue: 100,
                    color: color
                )
                .frame(height: 26)

                Text("\(Formatters.ramBytes(monitor.memory.usedBytes)) / \(Formatters.ramBytes(monitor.memory.totalBytes))")
                    .font(.system(size: 9.5))
                    .foregroundStyle(.secondary)
                    .monospacedDigit()
            }
        }
    }

    // MARK: - Network Card

    private var networkCard: some View {
        CardContainer {
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Label("Jaringan", systemImage: "network")
                        .font(.system(size: 12, weight: .semibold))
                    Spacer()
                    Text("\(monitor.network.activeInterface) • \(monitor.network.localIP)")
                        .font(.system(size: 10))
                        .foregroundStyle(.secondary)
                        .monospacedDigit()
                }

                HStack(spacing: 12) {
                    HStack(spacing: 6) {
                        Image(systemName: "arrow.down.circle.fill")
                            .foregroundStyle(.green)
                            .font(.system(size: 14))
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Download")
                                .font(.system(size: 9.5))
                                .foregroundStyle(.secondary)
                            Text(Formatters.speed(monitor.network.downloadBytesPerSec))
                                .font(.system(size: 12, weight: .semibold))
                                .monospacedDigit()
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)

                    HStack(spacing: 6) {
                        Image(systemName: "arrow.up.circle.fill")
                            .foregroundStyle(.blue)
                            .font(.system(size: 14))
                        VStack(alignment: .leading, spacing: 1) {
                            Text("Upload")
                                .font(.system(size: 9.5))
                                .foregroundStyle(.secondary)
                            Text(Formatters.speed(monitor.network.uploadBytesPerSec))
                                .font(.system(size: 12, weight: .semibold))
                                .monospacedDigit()
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
            }
        }
    }

    // MARK: - Battery Card

    private var batteryCard: some View {
        let bat = monitor.battery
        let iconName = bat.isCharging ? "battery.100percent.bolt" : "battery.100percent"
        let batColor: Color = bat.percentage <= 20 ? .red : (bat.isCharging ? .green : .primary)

        return CardContainer {
            VStack(alignment: .leading, spacing: 7) {
                HStack {
                    Label("Baterai", systemImage: iconName)
                        .font(.system(size: 12, weight: .semibold))
                    Spacer()
                    Text(bat.isCharging ? "Mengisi daya" : (bat.isPluggedIn ? "Terhubung AC" : "Baterai"))
                        .font(.system(size: 10.5))
                        .foregroundStyle(bat.isCharging ? .green : .secondary)
                }

                HStack(spacing: 12) {
                    Text("\(bat.percentage)%")
                        .font(.system(size: 19, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(batColor)

                    Spacer()

                    if let health = bat.healthPercent {
                        MetricChip(label: "Health", value: "\(health)%")
                    }
                    if let cycles = bat.cycleCount {
                        MetricChip(label: "Siklus", value: "\(cycles)")
                    }
                    if let w = bat.wattage {
                        MetricChip(label: "Daya", value: String(format: "%.1fW", abs(w)))
                    }
                }
            }
        }
    }

    // MARK: - Settings View

    private var settingsView: some View {
        ScrollView(.vertical, showsIndicators: false) {
            VStack(alignment: .leading, spacing: 12) {
                CardContainer {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Tampilkan di Menu Bar")
                            .font(.system(size: 12, weight: .semibold))
                        Text("Pilih indikator yang tampil langsung di bar atas MacBook:")
                            .font(.system(size: 10.5))
                            .foregroundStyle(.secondary)

                        Toggle("Temperatur (°C)", isOn: $monitor.showTempInBar)
                        Toggle("Storage Tersedia (GB)", isOn: $monitor.showStorageInBar)
                        Toggle("CPU Usage (%)", isOn: $monitor.showCPUInBar)
                        Toggle("RAM Usage (%)", isOn: $monitor.showRAMInBar)
                        Toggle("Kecepatan Jaringan", isOn: $monitor.showNetworkInBar)
                        if monitor.battery.isPresent {
                            Toggle("Baterai (%)", isOn: $monitor.showBatteryInBar)
                        }
                    }
                    .toggleStyle(.switch)
                    .controlSize(.small)
                    .font(.system(size: 12))
                }

                CardContainer {
                    VStack(alignment: .leading, spacing: 10) {
                        Text("Umum")
                            .font(.system(size: 12, weight: .semibold))

                        HStack {
                            Text("Interval Update")
                                .font(.system(size: 12))
                            Spacer()
                            Picker("", selection: $monitor.refreshInterval) {
                                Text("1 dtk").tag(1.0)
                                Text("2 dtk").tag(2.0)
                                Text("5 dtk").tag(5.0)
                            }
                            .pickerStyle(.segmented)
                            .labelsHidden()
                            .frame(width: 150)
                        }

                        Toggle("Jalankan saat Login", isOn: Binding(
                            get: { monitor.launchAtLogin },
                            set: { monitor.toggleLaunchAtLogin($0) }
                        ))
                        .toggleStyle(.switch)
                        .controlSize(.small)
                        .font(.system(size: 12))
                    }
                }
            }
            .padding(12)
        }
    }

    // MARK: - Footer

    private var footerBar: some View {
        HStack {
            Button {
                monitor.refreshAll(includeStorage: true)
            } label: {
                Label("Refresh", systemImage: "arrow.clockwise")
                    .font(.system(size: 11, weight: .medium))
            }
            .buttonStyle(.borderless)

            Spacer()

            Button {
                NSWorkspace.shared.open(URL(fileURLWithPath: "/System/Applications/Utilities/Activity Monitor.app"))
            } label: {
                Label("Activity Monitor", systemImage: "waveform.path.ecg")
                    .font(.system(size: 11, weight: .medium))
            }
            .buttonStyle(.borderless)

            Spacer()

            Button(role: .destructive) {
                NSApp.terminate(nil)
            } label: {
                Label("Keluar", systemImage: "power")
                    .font(.system(size: 11, weight: .medium))
            }
            .buttonStyle(.borderless)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
    }

    // MARK: - Helpers

    private func colorForTemperature(_ temp: Double) -> Color {
        if temp >= 85 { return .red }
        if temp >= 70 { return .orange }
        return .green
    }

    private func colorForUsage(_ ratio: Double) -> Color {
        if ratio >= 0.85 { return .red }
        if ratio >= 0.65 { return .orange }
        return .blue
    }
}

// MARK: - Reusable Subviews

private struct CardContainer<Content: View>: View {
    @ViewBuilder let content: Content

    var body: some View {
        content
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .fill(Color.primary.opacity(0.05))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 10, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.07), lineWidth: 0.5)
            )
    }
}

private struct StatusPill: View {
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.system(size: 9.5, weight: .semibold))
            .padding(.horizontal, 6)
            .padding(.vertical, 2)
            .background(color.opacity(0.16), in: Capsule())
            .foregroundStyle(color)
    }
}

private struct MetricChip: View {
    let label: String
    let value: String

    var body: some View {
        VStack(alignment: .leading, spacing: 1) {
            Text(label)
                .font(.system(size: 9.5))
                .foregroundStyle(.secondary)
            Text(value)
                .font(.system(size: 11.5, weight: .semibold))
                .monospacedDigit()
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}
