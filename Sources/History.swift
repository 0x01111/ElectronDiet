import Foundation
import SQLite3

final class History {
    private var db: OpaquePointer?
    private var failure: NSError {
        NSError(domain: "SQLite", code: Int(sqlite3_errcode(db)), userInfo: [
            NSLocalizedDescriptionKey: String(cString: sqlite3_errmsg(db))])
    }
    init(path: String) throws {
        guard sqlite3_open(path, &db) == SQLITE_OK else { throw failure }
        sqlite3_busy_timeout(db, 1000)
        try run("CREATE TABLE IF NOT EXISTS samples(t REAL, app TEXT, dt REAL, cpu REAL, rss REAL, bg INTEGER)")
        try run("CREATE INDEX IF NOT EXISTS byTime ON samples(t)")
    }
    deinit { sqlite3_close(db) }

    private func run(_ sql: String, _ args: [Double] = [], app: String? = nil,
                     row: (OpaquePointer) -> Void = { _ in }) throws {
        var q: OpaquePointer?
        guard sqlite3_prepare_v2(db, sql, -1, &q, nil) == SQLITE_OK, let stmt = q else { throw failure }
        defer { sqlite3_finalize(stmt) }
        for (i, v) in args.enumerated() { sqlite3_bind_double(stmt, Int32(i+1), v) }
        if let id = app {
            sqlite3_bind_text(stmt, Int32(args.count+1), id, -1, unsafeBitCast(-1, to: sqlite3_destructor_type.self))
        }
        while true {
            switch sqlite3_step(stmt) {
            case SQLITE_ROW: row(stmt)
            case SQLITE_DONE: return
            default: throw failure
            }
        }
    }

    func save(_ usage: [String: Usage], at t: Double, dt: Double, front: String?, prior: String?) throws {
        guard dt > 0 && dt < 45 else { return }
        try run("BEGIN")
        do {
            for (id, u) in usage {
                guard let cpu = u.cpu else { continue }
                let bg = front != nil && prior != nil && front != id && prior != id
                try run("INSERT INTO samples(t,dt,cpu,rss,bg,app) VALUES(?,?,?,?,?,?)",
                        [t,dt,cpu,Double(u.kb)/1024,bg ? 1 : 0], app: id)
            }
            try run("COMMIT")
        } catch {
            try? run("ROLLBACK")
            throw error
        }
    }

    func load(at t: Double) throws -> Day {
        var day = Day()
        try run("DELETE FROM samples WHERE t <= ? OR t > ?", [t-86400,t])
        try run("""
            SELECT app, sum(dt), sum(cpu*dt)/100, max(cpu),
            sum(cpu*dt*bg)/sum(dt*bg), sum(dt*bg), sum(rss*dt)/sum(dt)
            FROM samples GROUP BY app
            """) { q in
            let id = String(cString: sqlite3_column_text(q,0))
            func v(_ i: Int32) -> Double { sqlite3_column_double(q,i) }
            day.stats[id] = Stat(seconds:v(1), work:v(2), peak:v(3),
                background:v(5) > 0 ? v(4) : nil, bgSeconds:v(5), rss:v(6))
        }
        try run("""
            SELECT max(t), sum(c*d)/sum(d), sum(r*d)/sum(d) FROM
            (SELECT t, max(dt) d, sum(cpu) c, sum(rss) r FROM samples GROUP BY t)
            GROUP BY CAST(t/600 AS INTEGER) ORDER BY 1
            """) { q in
            day.trend.append((sqlite3_column_double(q,0),sqlite3_column_double(q,1),sqlite3_column_double(q,2)))
        }
        return day
    }
    func clear() throws { try run("DELETE FROM samples") }
}

struct Snapshot {
    var apps: Set<String>
    var live: [String: Usage]
    var day: Day
    var warning: String?
}

actor Engine {
    private var apps: Set<String>?
    private var previous: Frame?
    private var prior: String?
    private var history: History?
    private var refresh = 0.0
    private var day = Day()

    func erase() throws {
        guard let store = history else { throw CocoaError(.fileWriteUnknown) }
        try store.clear()
        day = Day()
        previous = nil
        refresh = 0
    }

    func poll(front: String?, reset: Bool, scan: Bool) throws -> Snapshot {
        if scan || apps == nil { apps = discover() }
        let ids = apps ?? []
        let frame = try capture(ids)
        let now = Date().timeIntervalSince1970
        let old = reset ? nil : previous
        let live = aggregate(frame, after: old)
        defer { previous = frame; prior = front }
        var warning: String?
        do {
            if history == nil {
                let folder = try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                    appropriateFor: nil, create: true).appendingPathComponent("ElectronDiet")
                try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                history = try History(path: folder.appendingPathComponent("history.sqlite").path)
            }
            if let before = old {
                try history?.save(live, at: now, dt: frame.time-before.time, front: front, prior: prior)
            }
            if let store = history, reset || scan || now >= refresh || (day.stats.isEmpty && !live.isEmpty) || now < refresh-60 {
                day = try store.load(at: now)
                refresh = now + 60
            }
        } catch { warning = error.localizedDescription }
        return Snapshot(apps: ids, live: live, day: day, warning: warning)
    }
}
