import Foundation

/// Thread-safe boolean used to signal the CPU worker threads to stop.
final class AtomicFlag {
    private let lock = NSLock()
    private var _value = false

    var value: Bool {
        get { lock.lock(); defer { lock.unlock() }; return _value }
        set { lock.lock(); _value = newValue; lock.unlock() }
    }
}

private final class CPUWorker {
    private var threads: [Thread] = []
    private let stopFlag = AtomicFlag()

    func start(threadCount: Int) {
        stop()
        stopFlag.value = false
        threads = (0..<max(1, threadCount)).map { index in
            let thread = Thread { [stopFlag] in
                var x = 1.0000001
                while !stopFlag.value {
                    for _ in 0..<50_000 {
                        x = (x.squareRoot() * x.squareRoot()) + 1.0000001
                        x = sin(x) * cos(x) + x.squareRoot()
                        if !x.isFinite { x = 1.0000001 }
                    }
                }
            }
            thread.name = "cpu-stress-\(index)"
            thread.qualityOfService = .userInteractive
            thread.threadPriority = 1.0
            thread.start()
            return thread
        }
    }

    func stop() {
        stopFlag.value = true
        threads.removeAll()
    }
}

private final class MemoryWorker {
    private var buffers: [UnsafeMutableRawPointer] = []
    private let chunkBytes = 25 * 1024 * 1024
    private let pageStride = 4096

    private(set) var allocatedMB = 0

    /// Allocates in chunks and writes a byte per page so the OS actually
    /// commits physical memory instead of leaving it as lazy/zero-fill.
    func grow(toTargetMB targetMB: Int) {
        while allocatedMB < targetMB {
            guard let raw = malloc(chunkBytes) else { break }
            let bytes = raw.assumingMemoryBound(to: UInt8.self)
            var offset = 0
            while offset < chunkBytes {
                bytes[offset] = UInt8(truncatingIfNeeded: offset)
                offset += pageStride
            }
            buffers.append(raw)
            allocatedMB += chunkBytes / (1024 * 1024)
        }
    }

    func releaseAll() {
        buffers.forEach { free($0) }
        buffers.removeAll()
        allocatedMB = 0
    }
}

@MainActor
final class StressEngine: ObservableObject {
    @Published var isCPUStressing = false
    @Published var isMemoryStressing = false
    @Published var isGPUStressing = false

    @Published var cpuThreadCount: Int
    @Published var memoryTargetMB: Double = 200
    @Published var allocatedMemoryMB = 0

    private let cpuWorker = CPUWorker()
    private let memoryWorker = MemoryWorker()
    private var memoryGrowthTimer: Timer?

    init() {
        cpuThreadCount = ProcessInfo.processInfo.activeProcessorCount
    }

    func toggleCPU() {
        isCPUStressing.toggle()
        if isCPUStressing {
            cpuWorker.start(threadCount: cpuThreadCount)
        } else {
            cpuWorker.stop()
        }
    }

    func toggleMemory() {
        isMemoryStressing.toggle()
        if isMemoryStressing {
            startMemoryGrowth()
        } else {
            stopMemoryGrowth()
        }
    }

    func toggleGPU() {
        isGPUStressing.toggle()
    }

    func stopAll() {
        isCPUStressing = false
        isMemoryStressing = false
        isGPUStressing = false
        cpuWorker.stop()
        stopMemoryGrowth()
        memoryWorker.releaseAll()
        allocatedMemoryMB = 0
    }

    private func startMemoryGrowth() {
        memoryGrowthTimer?.invalidate()
        memoryGrowthTimer = Timer.scheduledTimer(withTimeInterval: 0.2, repeats: true) { [weak self] _ in
            guard let self else { return }
            Task { @MainActor in
                self.memoryWorker.grow(toTargetMB: Int(self.memoryTargetMB))
                self.allocatedMemoryMB = self.memoryWorker.allocatedMB
            }
        }
    }

    private func stopMemoryGrowth() {
        memoryGrowthTimer?.invalidate()
        memoryGrowthTimer = nil
    }
}
