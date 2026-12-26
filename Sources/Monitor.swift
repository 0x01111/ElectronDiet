import Foundation
// libproc reports physical paths, including /private/var on macOS.
func physical(_ path: String) -> String {
    guard let resolved = realpath(path, nil) else { return path }
    defer { free(resolved) }
    return String(cString: resolved)
}

func discover() -> Set<String> {
    let fm = FileManager.default
    var apps = Set<String>()
    for root in ["/Applications", NSHomeDirectory() + "/Applications"] {
        guard let items = fm.enumerator(at: URL(fileURLWithPath: root),
            includingPropertiesForKeys: nil, options: [.skipsHiddenFiles, .skipsPackageDescendants]) else { continue }
        for case let url as URL in items where url.pathExtension == "app" {
            if fm.fileExists(atPath: url.path + "/Contents/Frameworks/Electron Framework.framework") {
                apps.insert(physical(url.path))
            }
        }
    }
    return apps
}

struct Usage {
    var cpu: Double?
    var kb = 0
    var count = 0
}

struct Reading {
    let app: String
    let start: UInt64
    let nanos: UInt64
    let kb: Int
}

struct Frame {
    var time: Double
    var processes: [Int32: Reading]
}

func capture(_ apps: Set<String>) throws -> Frame {
    var pids = [Int32](repeating: 0, count: Int(proc_listallpids(nil, 0)) + 256)
    let size = Int32(pids.count * MemoryLayout<Int32>.size)
    let count = proc_listallpids(&pids, size)
    guard count > 0, count < pids.count else { throw CocoaError(.fileReadUnknown) }
    var path = [CChar](repeating: 0, count: 4096)
    var frame = Frame(time: ProcessInfo.processInfo.systemUptime, processes: [:])
    for pid in pids.prefix(Int(count)) where pid > 0 {
        guard proc_pidpath(pid, &path, 4096) > 0 else { continue }
        let executable = String(cString: path)
        guard let end = executable.range(of: ".app/Contents/") else { continue }
        let app = String(executable[..<end.lowerBound]) + ".app"
        guard apps.contains(app) else { continue }
        var info = proc_taskallinfo()
        let bytes = Int32(MemoryLayout<proc_taskallinfo>.size)
        guard proc_pidinfo(pid, PROC_PIDTASKALLINFO, 0, &info, bytes) == bytes else { continue }
        let task = info.ptinfo
        let start = info.pbsd.pbi_start_tvsec * 1_000_000 + info.pbsd.pbi_start_tvusec
        frame.processes[pid] = Reading(app: app, start: start,
            nanos: task.pti_total_user + task.pti_total_system, kb: Int(task.pti_resident_size / 1024))
    }
    return frame
}

func aggregate(_ frame: Frame, after previous: Frame?) -> [String: Usage] {
    var result = [String: Usage]()
    for (pid, item) in frame.processes {
        var row = result[item.app] ?? Usage()
        row.kb += item.kb
        row.count += 1
        if let before = previous, let old = before.processes[pid],
           old.app == item.app, old.start == item.start, item.nanos >= old.nanos,
           frame.time > before.time, frame.time - before.time < 45 {
            row.cpu = (row.cpu ?? 0) + Double(item.nanos - old.nanos) / 1e7 / (frame.time - before.time)
        }
        result[item.app] = row
    }
    return result
}

func tr(_ zh: String, _ en: String) -> String {
    switch UserDefaults.standard.string(forKey: "language") {
    case "zh": return zh
    case "en": return en
    default: return Locale.preferredLanguages.first?.hasPrefix("zh") == true ? zh : en
    }
}
func percent(_ value: Double?) -> String { value.map { String(format: "%.1f%%", $0) } ?? "—" }
func label(_ id: String) -> String { URL(fileURLWithPath: id).deletingPathExtension().lastPathComponent }

struct Stat {
    var seconds: Double
    var work: Double
    var peak: Double
    var background: Double?
    var bgSeconds: Double
    var rss: Double
    var mean: Double { work * 100 / seconds }
    var tip: String {
        if bgSeconds >= 300 && (background ?? 0) >= 5 {
            return tr("后台均值 ≥5%，暂停同步后复测", "Background ≥5% · retest without sync")
        }
        if rss >= 1024 { return tr("RSS ≥1 GiB，关闭闲置窗口后复测", "RSS ≥1 GiB · retest with fewer windows") }
        return seconds < 300 ? tr("建议观察 5 分钟", "Observe for 5 min") : tr("未触发提示", "No flags")
    }
}

struct Day {
    var stats = [String: Stat]()
    var trend = [(Double, Double, Double)]()
    var ranking: [String] { stats.keys.sorted { stats[$0]!.work > stats[$1]!.work } }
}

func markdown(_ day: Day, live: [String: Usage]) -> String {
    var lines = ["# ElectronDiet 1.0.0 · 24h", "", "100% = 1 logical core. RSS includes shared pages. Background = not frontmost at both endpoints. History refreshes every minute.", "",
        "| App | Processes | CPU now | RSS now MiB | Observed min | CPU seconds | Mean CPU | Peak | Background CPU | Mean RSS MiB | Notes |",
        "|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|---|"]
    for id in day.ranking + live.keys.filter({ day.stats[$0] == nil }).sorted() {
        let name = label(id).components(separatedBy: .newlines).joined(separator: " ")
            .replacingOccurrences(of: "[", with: "&#91;").replacingOccurrences(of: "|", with: "&#124;").replacingOccurrences(of: "<", with: "&lt;")
        let row = live[id] ?? Usage()
        let s = day.stats[id]
        let history = s.map { "\(String(format: "%.1f", $0.seconds/60)) | \(String(format: "%.1f", $0.work)) | \(percent($0.mean)) | \(percent($0.peak)) | \(percent($0.background)) | \(Int($0.rss)) | \($0.tip)" } ?? "— | — | — | — | — | — | —"
        lines.append("| \(name) | \(row.count) | \(percent(row.cpu)) | \(row.kb / 1024) | \(history) |")
    }
    return lines.joined(separator: "\n") + "\n"
}
