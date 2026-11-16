import SwiftUI

struct StatsHistoryView: View {
    @ObservedObject var store: PomodoroStore

    var body: some View {
        let now = Date()
        let summary = store.summary(at: now)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                header

                metricsGrid(summary: summary)

                weeklyChartCard(points: summary.last7Days)

                recentSessionsSection
            }
            .padding(.horizontal, 24)
            .padding(.top, 14)
            .padding(.bottom, 24)
        }
        .scrollIndicators(.hidden)
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("专注统计")
                .font(.title2.weight(.bold))
                .foregroundStyle(PomodoroTheme.primaryText)
            Text("记录每一次完整的专注投入")
                .font(.footnote)
                .foregroundStyle(PomodoroTheme.secondaryText)
        }
    }

    private func metricsGrid(summary: FocusSummary) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            statCard(
                title: "今日完成",
                value: "\(summary.todayCount)",
                unit: "个番茄",
                symbol: "flame.fill",
                color: PomodoroTheme.focusAccent
            )
            statCard(
                title: "今日专注",
                value: "\(summary.todayMinutes)",
                unit: "分钟",
                symbol: "clock.fill",
                color: PomodoroTheme.longBreakAccent
            )
            statCard(
                title: "连续打卡",
                value: "\(summary.streakDays)",
                unit: "天",
                symbol: "calendar.badge.checkmark",
                color: PomodoroTheme.shortBreakAccent
            )
            statCard(
                title: "累计专注",
                value: "\(summary.totalMinutes)",
                unit: "分钟 (\(summary.totalCount)个)",
                symbol: "rosette",
                color: PomodoroTheme.primaryText
            )
        }
    }

    private func statCard(title: String, value: String, unit: String, symbol: String, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: symbol)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(color)
                Text(title)
                    .font(.caption.weight(.medium))
                    .foregroundStyle(PomodoroTheme.secondaryText)
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 26, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(PomodoroTheme.primaryText)
                Text(unit)
                    .font(.caption2)
                    .foregroundStyle(PomodoroTheme.faintText)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(PomodoroTheme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(PomodoroTheme.line, lineWidth: 0.75)
        )
    }

    private func weeklyChartCard(points: [DailyFocusPoint]) -> some View {
        let maxMinutes = max(50, points.map(\.minutes).max() ?? 50)
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("最近 7 天专注时长")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(PomodoroTheme.primaryText)
                Spacer()
                Text("单位：分钟")
                    .font(.caption2)
                    .foregroundStyle(PomodoroTheme.faintText)
            }

            HStack(alignment: .bottom, spacing: 12) {
                ForEach(points) { point in
                    let ratio = CGFloat(point.minutes) / CGFloat(maxMinutes)
                    let barHeight = max(6, min(110, ratio * 110))
                    VStack(spacing: 6) {
                        Text(point.minutes > 0 ? "\(point.minutes)" : "")
                            .font(.system(size: 10, weight: .medium, design: .rounded).monospacedDigit())
                            .foregroundStyle(point.isToday ? PomodoroTheme.focusAccent : PomodoroTheme.secondaryText)
                            .frame(height: 14)

                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(
                                point.minutes == 0
                                    ? PomodoroTheme.cardElevated
                                    : (point.isToday ? PomodoroTheme.focusAccent : PomodoroTheme.focusAccent.opacity(0.6))
                            )
                            .frame(maxWidth: .infinity)
                            .frame(height: barHeight)

                        Text(point.weekdayLabel)
                            .font(.caption2.weight(point.isToday ? .bold : .regular))
                            .foregroundStyle(point.isToday ? PomodoroTheme.primaryText : PomodoroTheme.faintText)
                    }
                }
            }
            .frame(height: 152, alignment: .bottom)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(PomodoroTheme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(PomodoroTheme.line, lineWidth: 0.75)
        )
    }

    private var recentSessionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("专注记录")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(PomodoroTheme.primaryText)
                Spacer()
                Text("共 \(store.sessions.count) 条")
                    .font(.caption)
                    .foregroundStyle(PomodoroTheme.faintText)
            }

            if store.sessions.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "timer")
                        .font(.system(size: 26, weight: .light))
                        .foregroundStyle(PomodoroTheme.faintText)
                    Text("还没有已完成的番茄记录")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(PomodoroTheme.secondaryText)
                    Text("完成一个专注时段后，会自动记录在这里。")
                        .font(.caption)
                        .foregroundStyle(PomodoroTheme.faintText)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(PomodoroTheme.card)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(PomodoroTheme.line, lineWidth: 0.75)
                )
            } else {
                VStack(spacing: 10) {
                    ForEach(store.sessions.prefix(30)) { session in
                        HStack(spacing: 12) {
                            Circle()
                                .fill(PomodoroTheme.focusAccent.opacity(0.2))
                                .frame(width: 36, height: 36)
                                .overlay(
                                    Image(systemName: "flame.fill")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(PomodoroTheme.focusAccent)
                                )

                            VStack(alignment: .leading, spacing: 3) {
                                Text(session.tag)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(PomodoroTheme.primaryText)
                                Text(PomodoroFormat.sessionTimestamp(session.endedAt))
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(PomodoroTheme.faintText)
                            }

                            Spacer()

                            Text("\(session.durationMinutes) 分钟")
                                .font(.subheadline.weight(.medium).monospacedDigit())
                                .foregroundStyle(PomodoroTheme.secondaryText)

                            Button {
                                store.deleteSession(id: session.id)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 13))
                                    .foregroundStyle(PomodoroTheme.faintText)
                                    .frame(width: 30, height: 30)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("删除这条记录")
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(PomodoroTheme.card)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(PomodoroTheme.line, lineWidth: 0.75)
                        )
                    }
                }
            }
        }
    }
}
