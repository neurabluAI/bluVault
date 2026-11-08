import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var privacyChannel: FlutterMethodChannel?
  private var coverViews: [ObjectIdentifier: UIView] = [:]

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    observePrivacyEvents()
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    guard let registrar = engineBridge.pluginRegistry.registrar(forPlugin: "MobileVaultPrivacy")
    else { return }
    let channel = FlutterMethodChannel(
      name: "mobilevault/privacy", binaryMessenger: registrar.messenger())
    channel.setMethodCallHandler { call, result in
      switch call.method {
      case "excludeFromBackup":
        guard let path = call.arguments as? String else {
          result(FlutterError(code: "bad_args", message: "path missing", details: nil))
          return
        }
        do {
          var url = URL(fileURLWithPath: path, isDirectory: true)
          var values = URLResourceValues()
          values.isExcludedFromBackup = true
          try url.setResourceValues(values)
          result(nil)
        } catch {
          result(FlutterError(code: "failed", message: error.localizedDescription, details: nil))
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
    privacyChannel = channel
  }

  // MARK: - Privacy cover

  /// Uses notifications instead of overriding scene delegate methods, so
  /// Flutter's own lifecycle handling stays untouched.
  private func observePrivacyEvents() {
    let center = NotificationCenter.default
    // App switcher / Control Center / incoming call: hide content before
    // iOS takes the app-switcher snapshot.
    center.addObserver(
      forName: UIScene.willDeactivateNotification, object: nil, queue: .main
    ) { [weak self] note in
      guard let scene = note.object as? UIWindowScene else { return }
      self?.setCovered(true, scene: scene)
    }
    center.addObserver(
      forName: UIScene.didActivateNotification, object: nil, queue: .main
    ) { [weak self] note in
      guard let scene = note.object as? UIWindowScene else { return }
      self?.setCovered(scene.screen.isCaptured, scene: scene)
    }
    // Screen recording, AirPlay or mirroring: cover while it's running.
    center.addObserver(
      forName: UIScreen.capturedDidChangeNotification, object: nil, queue: .main
    ) { [weak self] _ in
      for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
        self?.setCovered(
          scene.screen.isCaptured || scene.activationState != .foregroundActive,
          scene: scene)
      }
    }
    // Screenshots can't be blocked on iOS; tell Flutter so it can warn.
    center.addObserver(
      forName: UIApplication.userDidTakeScreenshotNotification, object: nil, queue: .main
    ) { [weak self] _ in
      self?.privacyChannel?.invokeMethod("screenshotTaken", arguments: nil)
    }
  }

  private func setCovered(_ covered: Bool, scene: UIWindowScene) {
    let key = ObjectIdentifier(scene)
    if !covered {
      coverViews.removeValue(forKey: key)?.removeFromSuperview()
      return
    }
    guard coverViews[key] == nil,
      let window = scene.windows.first(where: { $0.isKeyWindow }) ?? scene.windows.first
    else { return }
    let cover = UIVisualEffectView(effect: UIBlurEffect(style: .systemMaterial))
    cover.frame = window.bounds
    cover.autoresizingMask = [.flexibleWidth, .flexibleHeight]
    let icon = UIImageView(image: UIImage(systemName: "lock.fill"))
    icon.tintColor = .secondaryLabel
    icon.translatesAutoresizingMaskIntoConstraints = false
    cover.contentView.addSubview(icon)
    NSLayoutConstraint.activate([
      icon.centerXAnchor.constraint(equalTo: cover.contentView.centerXAnchor),
      icon.centerYAnchor.constraint(equalTo: cover.contentView.centerYAnchor),
      icon.widthAnchor.constraint(equalToConstant: 48),
      icon.heightAnchor.constraint(equalToConstant: 56),
    ])
    window.addSubview(cover)
    coverViews[key] = cover
  }
}
