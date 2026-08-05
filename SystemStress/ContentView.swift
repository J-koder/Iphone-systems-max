import SwiftUI

struct ContentView: View {
    @StateObject private var engine = StressEngine()
    @StateObject private var monitor = ResourceMonitor()

    private let maxMemoryTargetMB: Double = {
        let physicalMB = Double(ProcessInfo.processInfo.physicalMemory) / 1024 / 1024
        return (physicalMB * 0.6).rounded()
    }()

    var body: some View {
        NavigationStack {
            Form {
                Section("CPU") {
                    Toggle("Stress CPU", isOn: Binding(
                        get: { engine.isCPUStressing },
                        set: { _ in engine.toggleCPU() }
                    ))
                    Stepper("Threads: \(engine.cpuThreadCount)",
                            value: $engine.cpuThreadCount,
                            in: 1...(ProcessInfo.processInfo.activeProcessorCount * 2))
                        .disabled(engine.isCPUStressing)
                }

                Section("Memory") {
                    Toggle("Stress Memory", isOn: Binding(
                        get: { engine.isMemoryStressing },
                        set: { _ in engine.toggleMemory() }
                    ))
                    VStack(alignment: .leading) {
                        Text("Target: \(Int(engine.memoryTargetMB)) MB")
                        Slider(value: $engine.memoryTargetMB, in: 50...maxMemoryTargetMB, step: 25)
                            .disabled(engine.isMemoryStressing)
                    }
                    LabeledContent("Allocated", value: "\(engine.allocatedMemoryMB) MB")
                        .foregroundStyle(.secondary)
                }

                Section("GPU") {
                    Toggle("Stress GPU", isOn: Binding(
                        get: { engine.isGPUStressing },
                        set: { _ in engine.toggleGPU() }
                    ))
                    if engine.isGPUStressing {
                        GPUStressView()
                            .frame(height: 160)
                            .clipShape(RoundedRectangle(cornerRadius: 8))
                    }
                }

                Section("Live Readout") {
                    LabeledContent("App Memory", value: String(format: "%.0f MB", monitor.snapshot.appMemoryMB))
                    LabeledContent("Thermal State", value: monitor.snapshot.thermalState.description)
                        .foregroundStyle(monitor.snapshot.thermalState.color)
                    LabeledContent("Low Power Mode", value: monitor.snapshot.isLowPowerMode ? "On" : "Off")
                    LabeledContent("Active Cores", value: "\(monitor.snapshot.activeProcessorCount)")
                }

                Section {
                    Button(role: .destructive) {
                        engine.stopAll()
                    } label: {
                        Text("Stop All")
                            .frame(maxWidth: .infinity)
                    }
                }

                Section {
                    Text("This intentionally maxes out CPU, memory, and GPU to test how your device behaves under sustained load (thermal throttling, low-memory handling, battery drain). Expect the device to get hot, the battery to drain quickly, and iOS to terminate the app if memory use exceeds its limit — that's the OS protecting itself, not a bug. Use Stop All when you're done testing.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                }
            }
            .navigationTitle("System Stress")
            .onAppear { monitor.start() }
            .onDisappear { monitor.stop() }
        }
    }
}

private extension ProcessInfo.ThermalState {
    var description: String {
        switch self {
        case .nominal: return "Nominal"
        case .fair: return "Fair"
        case .serious: return "Serious"
        case .critical: return "Critical"
        @unknown default: return "Unknown"
        }
    }

    var color: Color {
        switch self {
        case .nominal: return .green
        case .fair: return .yellow
        case .serious: return .orange
        case .critical: return .red
        @unknown default: return .secondary
        }
    }
}

#Preview {
    ContentView()
}
