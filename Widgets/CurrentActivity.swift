import ActivityKit
import SwiftUI
import WidgetKit

struct CurrentActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: FocusActivity.self) { context in
            let skin = Companion.find(context.state.skin)
            HStack(spacing: 14) {
                Buddy(skin: skin).frame(width: 68, height: 68)
                VStack(alignment: .leading, spacing: 2) {
                    Text(label(context)).font(.subheadline.bold()).foregroundStyle(skin.accent)
                    Countdown(state: context.state).font(.system(size: 34, weight: .bold, design: .rounded))
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                if !context.isStale { TimerAction(state: context.state) }
            }
            .padding().foregroundStyle(skin.ink)
            .activityBackgroundTint(skin.background)
            .activitySystemActionForegroundColor(skin.ink)
            .widgetURL(URL(string: "rookiepomodoro://focus"))
        } dynamicIsland: { context in
            let skin = Companion.find(context.state.skin)
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Buddy(skin: skin).frame(width: 54, height: 54)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if !context.isStale { TimerAction(state: context.state) }
                }
                DynamicIslandExpandedRegion(.center) {
                    VStack(spacing: 2) {
                        Text(label(context)).font(.caption)
                        Countdown(state: context.state).font(.title.bold()).multilineTextAlignment(.center)
                    }
                }
                DynamicIslandExpandedRegion(.bottom) {
                    if let end = context.state.deadline {
                        ProgressView(timerInterval: end.addingTimeInterval(-Double(context.state.duration))...end,
                                     countsDown: false) { EmptyView() } currentValueLabel: { EmptyView() }
                            .tint(skin.accent).padding(.horizontal, 10)
                    }
                }
            } compactLeading: {
                Buddy(skin: skin).frame(width: 24, height: 24)
            } compactTrailing: {
                Countdown(state: context.state).font(.subheadline.bold()).frame(width: 50)
            } minimal: {
                Image(systemName: context.isStale ? "checkmark" : context.state.phase.symbolName)
                    .foregroundStyle(skin.accent)
            }
            .keylineTint(skin.accent)
            .widgetURL(URL(string: "rookiepomodoro://focus"))
        }
    }

    private func label(_ context: ActivityViewContext<FocusActivity>) -> String {
        context.state.phase.title + (context.isStale ? "结束" : (context.state.deadline == nil ? "已暂停" : "中"))
    }
}
