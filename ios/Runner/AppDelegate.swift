import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let channel = FlutterMethodChannel(
      name: "nadodwae/device",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    channel.setMethodCallHandler { call, result in
      DeviceBridge.handle(call, result: result)
    }
  }
}

/// 새 패키지 없이 아이폰 기능 세 가지만 쓴다: 원문 열기 · 휴대폰에 저장 · 마감 알림 예약
enum DeviceBridge {
  private static let stateKey = "nadodwae.state"
  private static let duePrefix = "due-"

  static func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
    let args = call.arguments as? [String: Any] ?? [:]
    let center = UNUserNotificationCenter.current()

    switch call.method {
    case "openUrl":
      guard let text = args["url"] as? String, let url = URL(string: text),
        url.scheme == "https"
      else {
        result(false)
        return
      }
      UIApplication.shared.open(url, options: [:]) { opened in result(opened) }

    case "loadState":
      result(UserDefaults.standard.string(forKey: stateKey))

    case "saveState":
      if let json = args["json"] as? String {
        UserDefaults.standard.set(json, forKey: stateKey)
      } else {
        UserDefaults.standard.removeObject(forKey: stateKey)
      }
      result(nil)

    case "requestNotifications":
      center.requestAuthorization(options: [.alert, .sound]) { allowed, _ in
        DispatchQueue.main.async { result(allowed) }
      }

    case "schedule":
      // 예전 마감 알림을 지우고 새로 예약한다. 빈 목록이면 지우기만 한다
      let items = args["items"] as? [[String: Any]] ?? []
      center.getPendingNotificationRequests { pending in
        let old = pending.map(\.identifier).filter { $0.hasPrefix(duePrefix) }
        center.removePendingNotificationRequests(withIdentifiers: old)
        for item in items {
          guard let id = item["id"] as? String,
            let title = item["title"] as? String,
            let body = item["body"] as? String,
            let year = item["year"] as? Int,
            let month = item["month"] as? Int,
            let day = item["day"] as? Int,
            let hour = item["hour"] as? Int
          else { continue }
          var when = DateComponents()
          when.timeZone = TimeZone(identifier: "Asia/Seoul")
          when.year = year
          when.month = month
          when.day = day
          when.hour = hour
          let trigger = UNCalendarNotificationTrigger(dateMatching: when, repeats: false)
          add(id: duePrefix + id, title: title, body: body, trigger: trigger)
        }
        DispatchQueue.main.async { result(items.count) }
      }

    case "testNotification":
      let trigger = UNTimeIntervalNotificationTrigger(timeInterval: 10, repeats: false)
      add(
        id: "test", title: args["title"] as? String ?? "나도돼",
        body: args["body"] as? String ?? "", trigger: trigger)
      result(true)

    default:
      result(FlutterMethodNotImplemented)
    }
  }

  private static func add(
    id: String, title: String, body: String, trigger: UNNotificationTrigger
  ) {
    let content = UNMutableNotificationContent()
    content.title = title
    content.body = body
    content.sound = .default
    UNUserNotificationCenter.current().add(
      UNNotificationRequest(identifier: id, content: content, trigger: trigger))
  }
}
