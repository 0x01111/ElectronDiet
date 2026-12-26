import SwiftUI

struct Dashboard: View {
    @ObservedObject var model: App
    @State private var history = false
    @State private var all = false
    @State private var memory = false
    @State private var confirm = false
    private var data: Snapshot { model.data }
    private var ids: [String] {
        if history { return data.day.ranking }
        let keys = all ? Array(data.apps) : Array(data.live.keys)
        return keys.sorted { a, b in
            let x = data.live[a] ?? Usage(), y = data.live[b] ?? Usage()
            if memory && x.kb != y.kb { return x.kb > y.kb }
            if x.cpu != y.cpu { return (x.cpu ?? -1) > (y.cpu ?? -1) }
            return a < b
        }
    }
    private var toolbar: some View {
        HStack {
            Picker("", selection: $history) {
                Text(tr("实时","Live")).tag(false)
                Text(tr("24 小时排行","24h ranking")).tag(true)
            }.labelsHidden().pickerStyle(.segmented).frame(width: 220)
            Spacer()
            Picker("", selection: $model.language) {
                Text(tr("自动","Auto")).tag("auto")
                Text("EN").tag("en")
                Text("中文").tag("zh")
            }.labelsHidden().pickerStyle(.menu).frame(width: 78)
            .help(tr("切换语言","Switch language"))
            Button(model.paused ? tr("继续","Resume") : tr("暂停","Pause")) { model.pause() }
            Button(tr("重新扫描","Rescan")) { model.update(scan: true) }.disabled(model.busy || model.paused)
            Button(tr("导出报告","Export report")) { model.export() }.buttonStyle(.borderedProminent)
            Button { confirm = true } label: { Image(systemName: "trash") }
                .help(tr("清除历史","Clear history")).disabled(model.busy)
        }
    }
    private func metric(_ title: String, _ value: String, _ icon: String, _ color: Color) -> some View {
        HStack(spacing: 14) {
            Image(systemName: icon).font(.title2).foregroundColor(color)
            VStack(alignment: .leading, spacing: 4) {
                Text(title).foregroundColor(.secondary)
                Text(value).font(.title2.bold()).monospacedDigit()
            }
        }.frame(maxWidth: .infinity, alignment: .leading).padding()
        .background(color.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
    }
    private var cards: some View {
        HStack {
            metric(tr("运行中 / 已安装","Running / Installed"), "\(data.live.count) / \(data.apps.count)", "square.stack.3d.up", .indigo)
            metric(tr("实时 CPU","Live CPU"), model.totalCPU, "cpu", .teal)
            metric(tr("实时 RSS","Live RSS"), "\(data.live.values.reduce(0) { $0 + $1.kb } / 1024) MiB", "memorychip", .orange)
        }
    }
    private var headers: [String] {
        history ? [tr("分钟","Min"), "CPU s", tr("均值","Mean"), tr("峰值","Peak"), tr("后台","BG"), "MiB"]
            : [tr("进程","PIDs"), "CPU", "RSS MiB", tr("24h 均值","24h avg"), tr("24h 峰值","24h peak"), tr("后台","BG")]
    }
    private func values(_ id: String) -> [String] {
        let row = data.live[id] ?? Usage()
        let s = data.day.stats[id]
        let stats = [percent(s?.mean), percent(s?.peak), percent(s?.background)]
        if history, let s = s {
            return [String(format: "%.1f", s.seconds/60), String(format: "%.1f", s.work)] + stats + [String(Int(s.rss))]
        }
        return [String(row.count), percent(row.cpu), String(row.kb/1024)] + stats
    }
    private func columns(_ values: [String]) -> some View {
        ForEach(0..<6, id: \.self) { i in
            Text(values[i]).frame(width: 72, alignment: .trailing)
        }
    }
    private func row(_ id: String) -> some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(label(id)).bold().lineLimit(1).help(id)
                if history, let stat = data.day.stats[id] {
                    Text(stat.tip).font(.caption).foregroundColor(.secondary).lineLimit(1).help(stat.tip)
                }
            }.frame(maxWidth: .infinity, alignment: .leading)
            columns(values(id))
        }.monospacedDigit().padding(10).background(Color.primary.opacity(0.04), in: RoundedRectangle(cornerRadius: 8))
    }
    var body: some View {
        VStack(spacing: 14) {
            toolbar
            cards
            if history {
                HStack {
                    Trend(points: data.day.trend, memory: false)
                    Trend(points: data.day.trend, memory: true)
                }
            } else {
                HStack {
                    Toggle(tr("显示未运行应用","Include stopped apps"), isOn: $all)
                    Spacer()
                    Picker(tr("排序","Sort"), selection: $memory) {
                        Text("CPU").tag(false)
                        Text("RSS").tag(true)
                    }.frame(width: 140)
                }
            }
            HStack {
                Text(history ? tr("按 CPU 秒排序 · 平均 RSS","CPU time ranking · mean RSS") : tr("应用","Application"))
                    .frame(maxWidth: .infinity, alignment: .leading)
                columns(headers)
            }.font(.callout).foregroundColor(.secondary).padding(.horizontal, 10)
            ScrollView {
                LazyVStack {
                    if ids.isEmpty {
                        Text(history ? tr("等待有效采样区间","Waiting for a measured interval") : tr("没有匹配的应用","No matching apps"))
                            .foregroundColor(.secondary).padding()
                    }
                    ForEach(ids, id: \.self) { id in row(id) }
                }
            }
            Divider()
            HStack {
                Text(model.paused ? tr("已暂停","Paused") : tr("窗口关闭后继续采样","Monitoring continues after close"))
                Spacer()
                Text(tr("历史每分钟刷新 · 后台指非前台 · RSS 含共享页","History updates every minute · BG = not frontmost · RSS includes shared pages"))
            }.font(.caption).foregroundColor(.secondary)
            if !model.message.isEmpty { Text(model.message).foregroundColor(.red) }
        }.padding(20).frame(minWidth: 830, minHeight: 540)
        .alert(tr("清除全部本地采样历史？","Delete all local history?"), isPresented: $confirm) {
            Button(tr("取消","Cancel"), role: .cancel) {}
            Button(tr("清除","Delete"), role: .destructive) { model.update(clear: true) }
        }
    }
}

struct Trend: View {
    let points: [(Double,Double,Double)]
    let memory: Bool
    var body: some View {
        let values = points.map { memory ? $0.2 : $0.1 }
        let peak = values.max() ?? 0
        let now = Date().timeIntervalSince1970
        return VStack(alignment: .leading) {
            HStack {
                Text(memory ? "RSS · MiB" : "CPU · %").bold()
                Spacer()
                Text(tr("10 分钟均值 · 最高 ","10 min avg · max ") + String(format: "%.1f", peak))
            }.font(.caption)
            Canvas { context, size in
                for (i, point) in points.enumerated() {
                    let x = max(0, min(1, 1-(now-point.0)/86400)) * (size.width-3)
                    let h = max(1, size.height * values[i] / max(peak, 0.001))
                    let rect = CGRect(x:x, y:size.height-h, width:max(2,size.width/144), height:h)
                    context.fill(Path(rect), with: .color(memory ? .orange : .teal))
                }
            }.frame(height: 58).background(Color.primary.opacity(0.035))
            HStack { Text("−24h"); Spacer(); Text("−12h"); Spacer(); Text(tr("现在","Now")) }.font(.caption2)
        }
    }
}
