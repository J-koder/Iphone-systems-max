import Foundation

struct SystemSnapshot {
    var appMemoryMB: Double = 0
    var thermalState: ProcessInfo.ThermalState = .nominal
    var isLowPowerMode = false
    var activeProcessorCount = ProcessInfo.processInfo.activeProcessorCount
}

@MainActor
final class ResourceMonitor: ObservableObject {
    @Published var snapshot = SystemSnapshot()
    private var timer: Timer?

    func start() {
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { [weak self] _ in
            Task { @MainActor in
                self?.refresh()
            }
        }
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    private func refresh() {
        snapshot = SystemSnapshot(
            appMemoryMB: Self.currentMemoryFootprintMB(),
            thermalState: ProcessInfo.processInfo.thermalState,
            isLowPowerMode: ProcessInfo.processInfo.isLowPowerModeEnabled,
            activeProcessorCount: ProcessInfo.processInfo.activeProcessorCount
        )
    }

    private static func currentMemoryFootprintMB() -> Double {
        var info = task_vm_info_data_t()
        var count = mach_msg_type_number_t(MemoryLayout<task_vm_info_data_t>.size / MemoryLayout<integer_t>.size)
        let result = withUnsafeMutablePointer(to: &info) { ptr -> kern_return_t in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                task_info(mach_task_self_, task_flavor_t(TASK_VM_INFO), intPtr, &count)
            }
        }
        guard result == KERN_SUCCESS else { return 0 }
        return Double(info.phys_footprint) / 1024.0 / 1024.0
    }
}
