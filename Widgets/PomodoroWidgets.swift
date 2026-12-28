import SwiftUI
import WidgetKit
import AppIntents

@main
struct PomodoroWidgets: WidgetBundle {
    var body: some Widget {
        TimerWidget()
        SummaryWidget()
        CurrentActivity()
        if #available(iOS 18.0, *) { TimerControl() }
    }
}

struct SnapshotEntry: TimelineEntry {
    let date: Date
    let state: TimerSnapshot
}

struct Provider: TimelineProvider {
    func placeholder(in context: Context) -> SnapshotEntry {
        var sample = TimerSnapshot()
        sample.minutes = [25, 50, 25, 75, 50, 100, 50]
        sample.count = 2
        sample.streak = 7
        return SnapshotEntry(date: .now, state: sample)
    }

    func getSnapshot(in context: Context, completion: @escaping (SnapshotEntry) -> Void) {
        if context.isPreview { completion(placeholder(in: context)); return }
        let now = Date()
        completion(SnapshotEntry(date: now, state: (WidgetBridge.read() ?? TimerSnapshot()).projected(at: now)))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<SnapshotEntry>) -> Void) {
        let now = Date()
        let saved = WidgetBridge.read()
        var current = (saved ?? TimerSnapshot()).projected(at: now)
        var entries = [SnapshotEntry(date: now, state: current)]
        // WidgetKit renders the seconds. Only schedule actual phase boundaries
        // and local midnights, with enough entries to tolerate delayed reloads.
        for _ in 0..<16 {
            guard let midnight = Calendar.current.date(byAdding: .day, value: 1, to: current.day) else { break }
            let date = min(current.deadline ?? midnight, midnight)
            current = current.projected(at: date)
            entries.append(SnapshotEntry(date: date, state: current))
            if current.deadline == nil && date >= midnight { break }
        }
        let refresh = saved == nil ? now.addingTimeInterval(900) : entries.last!.date
        completion(Timeline(entries: entries, policy: .after(refresh)))
    }
}

struct Countdown: View {
    let state: TimerSnapshot
    var body: some View {
        Group {
            if let end = state.deadline {
                Text(timerInterval: end.addingTimeInterval(-Double(state.duration))...end,
                     countsDown: true, showsHours: false)
            } else {
                Text(PomodoroFormat.clockString(seconds: state.seconds))
            }
        }
        .monospacedDigit().lineLimit(1).minimumScaleFactor(0.55)
    }
}

struct TimerAction: View {
    let state: TimerSnapshot
    var body: some View {
        Button(intent: TogglePomodoro()) {
            Image(systemName: state.deadline == nil ? "play.fill" : "pause.fill")
                .font(.body.bold()).foregroundStyle(.white)
                .frame(width: 40, height: 40)
                .background(Companion.find(state.skin).accent, in: Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(state.deadline == nil ? "开始计时" : "暂停计时")
    }
}

private struct TimerWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PomodoroClock", provider: Provider()) { entry in
            WidgetFace(state: entry.state, stats: false)
        }
        .configurationDisplayName("伙伴番茄钟")
        .description("随时开始、暂停或查看倒计时。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge,
                            .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

private struct SummaryWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "PomodoroStats", provider: Provider()) { entry in
            WidgetFace(state: entry.state, stats: true)
        }
        .configurationDisplayName("专注足迹")
        .description("查看今日番茄数、专注时长与七日趋势。")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge,
                            .accessoryCircular, .accessoryRectangular, .accessoryInline])
    }
}

private struct WidgetFace: View {
    @Environment(\.widgetFamily) private var family
    let state: TimerSnapshot
    let stats: Bool
    var skin: Companion { Companion.find(state.skin) }

    var body: some View {
        Group {
            switch family {
            case .accessoryInline:
                if stats {
                    Text("今日 \(state.count) 个番茄 · \(state.today) 分钟")
                } else if let end = state.deadline {
                    Text("\(state.phase.title) \(end, style: .timer)")
                } else {
                    Text("\(state.phase.title) \(PomodoroFormat.clockString(seconds: state.seconds))")
                }
            case .accessoryCircular:
                ZStack {
                    AccessoryWidgetBackground()
                    VStack(spacing: 1) {
                        Image(systemName: stats ? "flame.fill" : state.phase.symbolName).font(.caption)
                        if stats { Text("\(state.count) 个").font(.caption.bold()) }
                        else { Countdown(state: state).font(.caption.bold()).multilineTextAlignment(.center) }
                    }
                    .padding(4)
                }
            case .accessoryRectangular:
                VStack(alignment: .leading, spacing: 2) {
                    if stats {
                        Label("今日 \(state.count) 个番茄", systemImage: "flame.fill").font(.caption)
                        Text("\(state.today) 分钟").font(.title3.bold())
                    } else {
                        Label(state.phase.title, systemImage: state.phase.symbolName).font(.caption)
                        Countdown(state: state).font(.title2.bold())
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            default:
                home.foregroundStyle(skin.ink)
            }
        }
        .containerBackground(for: .widget) { skin.background }
        .widgetURL(URL(string: stats ? "rookiepomodoro://stats" : "rookiepomodoro://focus"))
    }

    @ViewBuilder private var home: some View {
        if family == .systemSmall {
            VStack(alignment: .leading, spacing: 2) {
                caption
                number
                Spacer(minLength: 0)
                HStack {
                    Buddy(skin: skin).frame(maxWidth: 62, maxHeight: 60)
                    Spacer(minLength: 0)
                    if stats { count } else { TimerAction(state: state) }
                }
            }
        } else {
            VStack(spacing: 12) {
                HStack(spacing: 10) {
                    Buddy(skin: skin).frame(maxWidth: 100, maxHeight: 110)
                    VStack(alignment: .leading, spacing: 3) {
                        caption
                        number
                        if stats { count }
                        else {
                            Text("今日 \(state.today) 分钟").font(.caption.weight(.medium))
                                .foregroundStyle(skin.secondary)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    if !stats { TimerAction(state: state) }
                }
                if family == .systemLarge {
                    Divider()
                    week
                } else if stats {
                    miniBars.frame(height: 26)
                }
            }
        }
    }

    private var caption: some View {
        Label(stats ? "今日专注" : state.phase.title,
              systemImage: stats ? "chart.bar.fill" : state.phase.symbolName)
            .font(.subheadline.bold()).foregroundStyle(skin.accent)
            .widgetAccentable()
    }

    private var number: some View {
        Group {
            if stats {
                HStack(alignment: .firstTextBaseline, spacing: 4) {
                    Text("\(state.today)")
                    Text("分钟").font(.caption.bold())
                }
            } else { Countdown(state: state) }
        }
        .font(.system(size: family == .systemSmall ? 36 : 43, weight: .bold, design: .rounded))
        .lineLimit(1).minimumScaleFactor(0.5)
    }

    private var count: some View {
        Text("\(state.count) 个番茄")
            .font(.caption.weight(.medium)).lineLimit(1).minimumScaleFactor(0.7)
    }

    private var week: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("近 7 天").bold()
                Spacer()
                Label("连续 \(state.streak) 天", systemImage: "flame.fill").foregroundStyle(skin.accent)
            }
            .font(.subheadline)
            miniBars
            HStack(spacing: 6) {
                ForEach(0..<7, id: \.self) { index in
                    let date = Calendar.current.date(byAdding: .day, value: index - 6, to: state.day) ?? state.day
                    Text(index == 6 ? "今" : PomodoroFormat.shortWeekday(for: date))
                        .font(.caption2).frame(maxWidth: .infinity)
                }
            }
            .foregroundStyle(skin.secondary)
        }
    }

    private var miniBars: some View {
        let maximum = max(25, state.minutes.max() ?? 0)
        return GeometryReader { box in
            HStack(alignment: .bottom, spacing: 6) {
                ForEach(state.minutes.indices, id: \.self) { i in
                    let height = box.size.height * CGFloat(state.minutes[i]) / CGFloat(maximum)
                    RoundedRectangle(cornerRadius: 5)
                        .fill(state.minutes[i] == 0 ? skin.track : skin.accent.opacity(i == 6 ? 1 : 0.5))
                        .frame(maxWidth: .infinity).frame(height: max(3, height))
                        .accessibilityLabel("\(state.minutes[i]) 分钟")
                }
            }
            .frame(height: box.size.height, alignment: .bottom)
        }
    }
}

@available(iOS 18.0, *)
struct TimerControl: ControlWidget {
    var body: some ControlWidgetConfiguration {
        StaticControlConfiguration(kind: "PomodoroControl") {
            ControlWidgetButton(action: TogglePomodoro()) {
                Label("开始或暂停", systemImage: "timer")
            }
        }
        .displayName("番茄钟")
        .description("开始、暂停或继续当前计时。")
    }
}
