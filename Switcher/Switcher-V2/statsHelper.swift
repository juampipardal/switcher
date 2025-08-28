//
//  statsHelper.swift
//  Switcher
//
//  Created by Juan Pablo Pardal on 27/8/25.
//


import Darwin
import Foundation

struct ProcessStats {
    let pid: pid_t
    let cpuUsage: Double
    let memory: UInt64
    let diskRead: UInt64
    let diskWrite: UInt64
}


// Guarda el último muestreo de CPU para calcular % entre intervalos
private var lastCPUTimes: [pid_t: (user: UInt64, system: UInt64, timestamp: Date)] = [:]

func getCPUAndMemoryUsage(pid: pid_t) -> (cpu: Double, memory: UInt64)? {
    var taskInfo = proc_taskinfo()
    let size = MemoryLayout<proc_taskinfo>.stride
    let result = proc_pidinfo(pid, PROC_PIDTASKINFO, 0, &taskInfo, Int32(size))
    guard result == Int32(size) else { return nil }

    let memory = taskInfo.pti_resident_size

    // tiempos acumulados de CPU (nanosegundos)
    let totalUser = taskInfo.pti_total_user
    let totalSystem = taskInfo.pti_total_system
    let now = Date()

    var cpuPercent: Double = 0
    if let last = lastCPUTimes[pid] {
        let deltaUser = Double(totalUser - last.user)
        let deltaSystem = Double(totalSystem - last.system)
        let deltaTime = now.timeIntervalSince(last.timestamp)

        // Convertimos nanosegundos → segundos
        let deltaCPU = (deltaUser + deltaSystem) / 1_000_000_000.0
        // % CPU = (tiempo CPU usado / intervalo real) * 100
        cpuPercent = (deltaCPU / deltaTime) * 100.0
    }

    lastCPUTimes[pid] = (user: totalUser, system: totalSystem, timestamp: now)

    return (cpu: cpuPercent, memory: memory)
}

func getIOUsage(pid: pid_t) -> (diskRead: UInt64, diskWrite: UInt64)? {
    var rusage = rusage_info_v2()
    let result = withUnsafeMutablePointer(to: &rusage) {
        $0.withMemoryRebound(to: rusage_info_t?.self, capacity: 1) {
            proc_pid_rusage(pid, RUSAGE_INFO_V2, $0)
        }
    }
    guard result == 0 else { return nil }
    return (diskRead: rusage.ri_diskio_bytesread, diskWrite: rusage.ri_diskio_byteswritten)
}

