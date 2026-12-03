import SwiftUI
import UserNotifications

// Several kitchen timers at once; each one rings (a notification) when it ends, even if the app is in the background.
struct KitchenTimer: Identifiable { let id = UUID(); let label: String; let end: Date }

@MainActor final class TimerCenter: ObservableObject {
    @Published var timers: [KitchenTimer] = []

    func start(label: String, seconds: Int) {
        let t = KitchenTimer(label: label, end: Date().addingTimeInterval(Double(seconds)))
        timers.append(t)
        let center = UNUserNotificationCenter.current()
        center.requestAuthorization(options: [.alert, .sound]) { _, _ in
            let c = UNMutableNotificationContent(); c.title = "Timer done"; c.body = label; c.sound = .default
            center.add(UNNotificationRequest(identifier: t.id.uuidString, content: c, trigger: UNTimeIntervalNotificationTrigger(timeInterval: Double(max(1, seconds)), repeats: false)))
        }
    }
    func stop(_ t: KitchenTimer) {
        timers.removeAll { $0.id == t.id }
        UNUserNotificationCenter.current().removePendingNotificationRequests(withIdentifiers: [t.id.uuidString])
    }
    func clearFinished(now: Date) { timers.removeAll { $0.end < now.addingTimeInterval(-60) } }
}

struct TimerStrip: View {
    @ObservedObject var center: TimerCenter
    var body: some View {
        if !center.timers.isEmpty {
            TimelineView(.periodic(from: .now, by: 1)) { ctx in
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack {
                        ForEach(center.timers) { t in
                            let left = Int(t.end.timeIntervalSince(ctx.date).rounded(.up))
                            HStack(spacing: 6) {
                                Image(systemName: left <= 0 ? "bell.fill" : "timer")
                                Text(left <= 0 ? "Done" : TimeTemp.countdown(left)).monospacedDigit().bold()
                                Text(t.label).lineLimit(1).font(.footnote)
                                Button { center.stop(t) } label: { Image(systemName: "xmark.circle.fill") }.buttonStyle(.plain).accessibilityLabel("Stop timer")
                            }
                            .foregroundStyle(left <= 0 ? .white : Theme.honey).padding(.vertical, 5).padding(.horizontal, 10)
                            .background(left <= 0 ? Theme.honey : Theme.honey.opacity(0.15), in: Capsule())
                        }
                    }.padding(.horizontal)
                }
            }
        }
    }
}
import RecipeCore
