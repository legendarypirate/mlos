import Flutter
import UIKit
import UserNotifications

@main
@objc class AppDelegate: FlutterAppDelegate {
  private let blockedActionMessage = "Уг үйлдлийг хийх боломжгүй"
  private var recordingBlocker: UIView?
  private var apnsFailReason: String?
  private var pendingApnsResult: FlutterResult?
  private var lastApnsTokenHex: String?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if #available(iOS 10.0, *) {
      UNUserNotificationCenter.current().delegate = self
    }
    let ok = super.application(application, didFinishLaunchingWithOptions: launchOptions)

    DispatchQueue.main.async { [weak self] in
      self?.bindApnsChannel()
      self?.bindUiChannel()
      self?.updateRecordingBlocker()
    }

    NotificationCenter.default.addObserver(
      self,
      selector: #selector(screenCaptureChanged),
      name: UIScreen.capturedDidChangeNotification,
      object: nil
    )
    NotificationCenter.default.addObserver(
      self,
      selector: #selector(userDidTakeScreenshot),
      name: UIApplication.userDidTakeScreenshotNotification,
      object: nil
    )

    return ok
  }

  override func applicationDidBecomeActive(_ application: UIApplication) {
    super.applicationDidBecomeActive(application)
  }

  /// Do not assign Messaging.apnsToken here — FlutterFire owns sandbox vs production type.
  override func application(
    _ application: UIApplication,
    didRegisterForRemoteNotificationsWithDeviceToken deviceToken: Data
  ) {
    super.application(application, didRegisterForRemoteNotificationsWithDeviceToken: deviceToken)
    apnsFailReason = nil
    let hex = deviceToken.map { String(format: "%02.2hhx", $0) }.joined()
    lastApnsTokenHex = hex
    NSLog("[FCM] APNs token received (%d bytes)", deviceToken.count)
    completeApnsRegister(hex)
  }

  override func application(
    _ application: UIApplication,
    didFailToRegisterForRemoteNotificationsWithError error: Error
  ) {
    apnsFailReason = error.localizedDescription
    NSLog("[FCM] APNs registration failed: \(error.localizedDescription)")
    super.application(application, didFailToRegisterForRemoteNotificationsWithError: error)
    completeApnsRegister(
      FlutterError(code: "apns-failed", message: error.localizedDescription, details: nil)
    )
  }

  /// Show banners while the app is open (local + remote). Required on Simulator
  /// where APNs never presents a system alert.
  override func userNotificationCenter(
    _ center: UNUserNotificationCenter,
    willPresent notification: UNNotification,
    withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
  ) {
    if #available(iOS 14.0, *) {
      completionHandler([.banner, .list, .badge, .sound])
    } else {
      completionHandler([.alert, .badge, .sound])
    }
  }

  private func bindApnsChannel(attempt: Int = 0) {
    guard let controller = window?.rootViewController as? FlutterViewController else {
      if attempt < 30 {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
          self?.bindApnsChannel(attempt: attempt + 1)
        }
      }
      return
    }
    let channel = FlutterMethodChannel(name: "mlos/apns", binaryMessenger: controller.binaryMessenger)
    channel.setMethodCallHandler { [weak self] call, result in
      switch call.method {
      case "register":
        self?.apnsFailReason = nil
        if let hex = self?.lastApnsTokenHex {
          result(hex)
          return
        }
        self?.pendingApnsResult = result
        UIApplication.shared.registerForRemoteNotifications()
      case "lastError":
        result(self?.apnsFailReason)
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  private func bindUiChannel(attempt: Int = 0) {
    guard let controller = window?.rootViewController as? FlutterViewController else {
      if attempt < 30 {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.1) { [weak self] in
          self?.bindUiChannel(attempt: attempt + 1)
        }
      }
      return
    }
    let channel = FlutterMethodChannel(name: "mlos/ui", binaryMessenger: controller.binaryMessenger)
    channel.setMethodCallHandler { call, result in
      result(nil)
    }
  }

  private func completeApnsRegister(_ value: Any?) {
    guard let pending = pendingApnsResult else { return }
    pendingApnsResult = nil
    pending(value)
  }

  deinit {
    NotificationCenter.default.removeObserver(self)
  }

  @objc private func screenCaptureChanged() {
    updateRecordingBlocker()
    if UIScreen.main.isCaptured {
      showBlockedActionAlert()
    }
  }

  @objc private func userDidTakeScreenshot() {
    showBlockedActionAlert()
  }

  private func appWindow() -> UIWindow? {
    if let window = self.window { return window }
    let scenes = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }
    return scenes.flatMap(\.windows).first(where: \.isKeyWindow)
      ?? scenes.flatMap(\.windows).first
  }

  private func showBlockedActionAlert() {
    var presenter: UIViewController? = window?.rootViewController
    while let presented = presenter?.presentedViewController {
      presenter = presented
    }
    // Avoid stacking alerts if the user keeps trying.
    if presenter is UIAlertController { return }

    let alert = UIAlertController(
      title: nil,
      message: blockedActionMessage,
      preferredStyle: .alert
    )
    alert.addAction(UIAlertAction(title: "OK", style: .default))
    presenter?.present(alert, animated: true)
  }

  /// Block screen recording / mirroring with an on-screen message.
  private func updateRecordingBlocker() {
    guard let window = self.window else { return }

    let isCaptured = UIScreen.main.isCaptured
    if isCaptured {
      if recordingBlocker == nil {
        let blocker = UIView(frame: window.bounds)
        blocker.backgroundColor = .black
        blocker.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        blocker.isUserInteractionEnabled = true

        let label = UILabel()
        label.text = blockedActionMessage
        label.textColor = .white
        label.font = .systemFont(ofSize: 17, weight: .semibold)
        label.textAlignment = .center
        label.numberOfLines = 0
        label.translatesAutoresizingMaskIntoConstraints = false
        blocker.addSubview(label)
        NSLayoutConstraint.activate([
          label.centerXAnchor.constraint(equalTo: blocker.centerXAnchor),
          label.centerYAnchor.constraint(equalTo: blocker.centerYAnchor),
          label.leadingAnchor.constraint(equalTo: blocker.leadingAnchor, constant: 24),
          label.trailingAnchor.constraint(equalTo: blocker.trailingAnchor, constant: -24),
        ])

        window.addSubview(blocker)
        recordingBlocker = blocker
      }
      window.bringSubviewToFront(recordingBlocker!)
    } else {
      recordingBlocker?.removeFromSuperview()
      recordingBlocker = nil
    }
  }
}
