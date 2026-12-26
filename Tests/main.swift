import Foundation

let id = "/Applications/测试 | App.app"
func frame(_ t: Double, _ start: UInt64, _ n: UInt64) -> Frame {
    Frame(time:t, processes:[
        11: Reading(app:id, start:start, nanos:n, kb:1024),
        12: Reading(app:id, start:start, nanos:n, kb:2048)])
}
let first = frame(1,1,0)
let next = frame(6,1,3_000_000_000)
let rows = aggregate(next, after:first)
precondition(rows[id]?.count == 2 && rows[id]?.kb == 3072 && rows[id]?.cpu == 120)
precondition(aggregate(first, after:nil)[id]?.cpu == nil)
precondition(aggregate(frame(11,2,5_000_000_000), after:next)[id]?.cpu == nil)
precondition(aggregate(frame(66,1,5_000_000_000), after:next)[id]?.cpu == nil)
precondition(aggregate(frame(10,1,1), after:next)[id]?.cpu == nil)
let db = try History(path: ":memory:")
try db.save(rows, at:1, dt:5, front:nil, prior:nil)
try db.save(rows, at:100000, dt:5, front:id, prior:"other")
let idle = [id: Usage(cpu:0,kb:1024,count:1)]
try db.save(idle, at:100015, dt:15, front:"other", prior:"other")
let day = try db.load(at:100015)
let s = day.stats[id]!
precondition(s.mean == 30 && s.work == 6 && s.background == 0 && s.bgSeconds == 15)
precondition(s.rss == 1.5 && s.peak == 120 && day.trend.count == 1)
let report = markdown(day, live:rows)
precondition(report.contains("测试 &#124; App") && !report.contains("/Applications"))
try db.clear()
let empty = try db.load(at:100015)
precondition(empty.stats.isEmpty)
let fixture = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString + " 中文.app")
let executable = fixture.appendingPathComponent("Contents/MacOS/Test Helper")
try FileManager.default.createDirectory(at: executable.deletingLastPathComponent(), withIntermediateDirectories: true)
defer { try? FileManager.default.removeItem(at: fixture) }
try FileManager.default.copyItem(at: URL(fileURLWithPath: "/bin/sleep"), to: executable)
let helper = Process()
helper.executableURL = executable
helper.arguments = ["10"]
try helper.run()
defer { if helper.isRunning { helper.terminate() }; helper.waitUntilExit() }
let key = physical(fixture.path)
let measured = aggregate(try capture([key]), after: nil)
precondition(measured[key]?.count == 1)
print("Unicode process integration passed")
let apps = discover()
let base = try capture(apps)
Thread.sleep(forTimeInterval:1)
let live = aggregate(try capture(apps), after:base)
print("Installed:", apps.count, "Running:", live.count)
for (path,row) in live { print(label(path), row.count, row.kb/1024, percent(row.cpu)) }
print("All checks passed")
