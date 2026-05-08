import AppKit
import UserNotifications

let app = NSApplication.shared
app.setActivationPolicy(.prohibited)

let args = Array(CommandLine.arguments.dropFirst())
var title = "Notifier"
var body  = ""
var sound = "Basso"

var i = 0
while i < args.count {
    switch args[i] {
    case "-title":   i += 1; if i < args.count { title = args[i] }
    case "-message": i += 1; if i < args.count { body  = args[i] }
    case "-sound":   i += 1; if i < args.count { sound = args[i] }
    default: break
    }
    i += 1
}

var done = false
let center = UNUserNotificationCenter.current()

center.requestAuthorization(options: [.alert, .sound]) { granted, _ in
    guard granted else { done = true; return }

    let content = UNMutableNotificationContent()
    content.title = title
    content.body  = body
    content.sound = UNNotificationSound(named: UNNotificationSoundName(rawValue: sound))

    let req = UNNotificationRequest(identifier: UUID().uuidString, content: content, trigger: nil)
    center.add(req) { _ in
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) { done = true }
    }
}

let timeout = Date(timeIntervalSinceNow: 10)
while !done && Date() < timeout {
    RunLoop.main.run(until: Date(timeIntervalSinceNow: 0.1))
}
