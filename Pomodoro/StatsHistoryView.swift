import SwiftUI

struct StatsHistoryView: View {
    @ObservedObject var store: PomodoroStore

    var body: some View {
        let now = Date()
        let summary = store.summary(at: now)

        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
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

    private func metricsGrid(summary: FocusSummary) -> some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)], spacing: 12) {
            statCard(
                title: "今日完成",
                value: "\(summary.todayCount)",
                unit: "个番茄",
                symbol: "flame.fill",
                color: store.theme.accent
            )
            statCard(
                title: "今日专注",
                value: "\(summary.todayMinutes)",
                unit: "分钟",
                symbol: "clock.fill",
                color: store.theme.accent
            )
            statCard(
                title: "连续打卡",
                value: "\(summary.streakDays)",
                unit: "天",
                symbol: "calendar.badge.checkmark",
                color: store.theme.accent
            )
            statCard(
                title: "累计专注",
                value: "\(summary.totalMinutes)",
                unit: "分钟 (\(summary.totalCount)个)",
                symbol: "rosette",
                color: store.theme.ink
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
                    .foregroundStyle(store.theme.secondary)
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(.system(size: 26, weight: .bold, design: .rounded).monospacedDigit())
                    .foregroundStyle(store.theme.ink)
                Text(unit)
                    .font(.caption2)
                    .foregroundStyle(store.theme.secondary)
                    .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(16)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(store.theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(store.theme.track, lineWidth: 0.75)
        )
    }

    private func weeklyChartCard(points: [DailyFocusPoint]) -> some View {
        let maxMinutes = max(50, points.map(\.minutes).max() ?? 50)
        return VStack(alignment: .leading, spacing: 14) {
            HStack {
                Text("最近 7 天专注时长")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(store.theme.ink)
                Spacer()
                Text("分钟")
                    .font(.caption2)
                    .foregroundStyle(store.theme.secondary)
            }

            HStack(alignment: .bottom, spacing: 12) {
                ForEach(points) { point in
                    let ratio = CGFloat(point.minutes) / CGFloat(maxMinutes)
                    let barHeight = max(6, min(110, ratio * 110))
                    VStack(spacing: 6) {
                        Text(point.minutes > 0 ? "\(point.minutes)" : "")
                            .font(.system(size: 10, weight: .medium, design: .rounded).monospacedDigit())
                            .foregroundStyle(point.isToday ? store.theme.accent : store.theme.secondary)
                            .frame(height: 14)

                        RoundedRectangle(cornerRadius: 6, style: .continuous)
                            .fill(
                                point.minutes == 0
                                    ? store.theme.track
                                    : (point.isToday ? store.theme.accent : store.theme.accent.opacity(0.6))
                            )
                            .frame(maxWidth: .infinity)
                            .frame(height: barHeight)

                        Text(point.weekdayLabel)
                            .font(.caption2.weight(point.isToday ? .bold : .regular))
                            .foregroundStyle(point.isToday ? store.theme.ink : store.theme.secondary)
                    }
                }
            }
            .frame(height: 152, alignment: .bottom)
        }
        .padding(18)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(store.theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(store.theme.track, lineWidth: 0.75)
        )
    }

    private var recentSessionsSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("专注记录")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(store.theme.ink)
                Spacer()
                Text("共 \(store.sessions.count) 条")
                    .font(.caption)
                    .foregroundStyle(store.theme.secondary)
            }

            if store.sessions.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "timer")
                        .font(.system(size: 26, weight: .light))
                        .foregroundStyle(store.theme.secondary)
                    Text("还没有已完成的番茄记录")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(store.theme.secondary)
                    Text("完成一个专注时段后，会自动记录在这里。")
                        .font(.caption)
                        .foregroundStyle(store.theme.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 32)
                .background(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .fill(store.theme.card)
                )
                .overlay(
                    RoundedRectangle(cornerRadius: 18, style: .continuous)
                        .stroke(store.theme.track, lineWidth: 0.75)
                )
            } else {
                VStack(spacing: 10) {
                    ForEach(store.sessions.prefix(30)) { session in
                        HStack(spacing: 12) {
                            Circle()
                                .fill(store.theme.accent.opacity(0.2))
                                .frame(width: 36, height: 36)
                                .overlay(
                                    Image(systemName: "flame.fill")
                                        .font(.system(size: 14, weight: .semibold))
                                        .foregroundStyle(store.theme.accent)
                                )

                            VStack(alignment: .leading, spacing: 3) {
                                Text(session.tag)
                                    .font(.subheadline.weight(.semibold))
                                    .foregroundStyle(store.theme.ink)
                                Text(PomodoroFormat.sessionTimestamp(session.endedAt))
                                    .font(.caption2.monospacedDigit())
                                    .foregroundStyle(store.theme.secondary)
                            }

                            Spacer()

                            Text("\(session.durationMinutes) 分钟")
                                .font(.subheadline.weight(.medium).monospacedDigit())
                                .foregroundStyle(store.theme.secondary)

                            Button {
                                store.deleteSession(id: session.id)
                            } label: {
                                Image(systemName: "trash")
                                    .font(.system(size: 13))
                                    .foregroundStyle(store.theme.secondary)
                                    .frame(width: 30, height: 30)
                            }
                            .buttonStyle(.plain)
                            .accessibilityLabel("删除这条记录")
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .fill(store.theme.card)
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 16, style: .continuous)
                                .stroke(store.theme.track, lineWidth: 0.75)
                        )
                    }
                }
            }
        }
    }
}
