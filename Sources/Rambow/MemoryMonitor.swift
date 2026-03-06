import Foundation

enum MemoryStatus {
    case green
    case yellow
    case red

    var label: String {
        switch self {
        case .green:  return "Plenty Free"
        case .yellow: return "Cooking with Gas"
        case .red:    return "Paging Danger"
        }
    }
}

struct MemoryStats {
    let total: UInt64
    let free: UInt64
    let active: UInt64
    let inactive: UInt64
    let wired: UInt64
    let compressed: UInt64
    let purgeable: UInt64
    let swapUsed: UInt64
    let pageouts: UInt64

    var available: UInt64 {
        free + inactive
    }

    var availablePercent: Double {
        guard total > 0 else { return 0 }
        return Double(available) / Double(total) * 100.0
    }

    var status: MemoryStatus {
        if swapUsed > 2_000_000_000 || availablePercent < 10 {
            return .red
        }
        if swapUsed > 100_000_000 || availablePercent < 25 {
            return .yellow
        }
        return .green
    }

    static func current() -> MemoryStats {
        let pageSize = UInt64(vm_page_size)

        // Total physical memory
        var total: UInt64 = 0
        var totalSize = MemoryLayout<UInt64>.size
        sysctlbyname("hw.memsize", &total, &totalSize, nil, 0)

        // VM statistics via Mach API
        var vmStats = vm_statistics64_data_t()
        var count = mach_msg_type_number_t(
            MemoryLayout<vm_statistics64_data_t>.stride / MemoryLayout<integer_t>.stride
        )

        let kr = withUnsafeMutablePointer(to: &vmStats) { ptr in
            ptr.withMemoryRebound(to: integer_t.self, capacity: Int(count)) { intPtr in
                host_statistics64(mach_host_self(), HOST_VM_INFO64, intPtr, &count)
            }
        }

        guard kr == KERN_SUCCESS else {
            return MemoryStats(
                total: total, free: 0, active: 0, inactive: 0,
                wired: 0, compressed: 0, purgeable: 0, swapUsed: 0, pageouts: 0
            )
        }

        // Swap usage
        var swapUsed: UInt64 = 0
        var swapSize = 0
        // Get the size of xsw_usage first
        sysctlbyname("vm.swapusage", nil, &swapSize, nil, 0)
        if swapSize > 0 {
            var buffer = [UInt8](repeating: 0, count: swapSize)
            sysctlbyname("vm.swapusage", &buffer, &swapSize, nil, 0)
            // xsu_used is the third UInt64 field (offset 16)
            if swapSize >= 24 {
                buffer.withUnsafeBufferPointer { ptr in
                    ptr.baseAddress!.withMemoryRebound(to: UInt64.self, capacity: 3) { u64ptr in
                        swapUsed = u64ptr[2]
                    }
                }
            }
        }

        return MemoryStats(
            total: total,
            free: UInt64(vmStats.free_count) * pageSize,
            active: UInt64(vmStats.active_count) * pageSize,
            inactive: UInt64(vmStats.inactive_count) * pageSize,
            wired: UInt64(vmStats.wire_count) * pageSize,
            compressed: UInt64(vmStats.compressor_page_count) * pageSize,
            purgeable: UInt64(vmStats.purgeable_count) * pageSize,
            swapUsed: swapUsed,
            pageouts: vmStats.pageouts
        )
    }
}
