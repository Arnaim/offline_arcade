import Flutter
import UIKit
import AVFoundation

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private var arcadeAudio: ArcadeAudio?
  private var arcadeChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)
    let audio = ArcadeAudio()
    arcadeAudio = audio
    let channel = FlutterMethodChannel(
      name: "offline_arcade/audio",
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    arcadeChannel = channel
    channel.setMethodCallHandler { [weak audio] call, result in
      guard let audio = audio else {
        result(false)
        return
      }
      let args = call.arguments as? [String: Any] ?? [:]
      switch call.method {
      case "settings":
        audio.configure(
          music: args["music"] as? Bool ?? false,
          effects: args["effects"] as? Bool ?? true,
          musicVolume: args["musicVolume"] as? Double ?? 0.45,
          effectsVolume: args["effectsVolume"] as? Double ?? 0.7
        )
        result(audio.available)
      case "effect":
        result(audio.play(args["name"] as? String ?? "tap"))
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }
}

/// Uses the existing original local WAV assets for both iOS and Android.
/// Ambient audio respects mute/silent mode; no background audio entitlement.
private final class ArcadeAudio {
  private let session = AVAudioSession.sharedInstance()
  private let allowed = ["tap", "correct", "wrong", "finish", "achievement", "pad0", "pad1", "pad2", "pad3"]
  private var loop: AVAudioPlayer?
  private var players: [String: AVAudioPlayer] = [:]
  private var observers: [NSObjectProtocol] = []
  private var active = UIApplication.shared.applicationState == .active
  private var interrupted = false
  private var musicEnabled = false
  private var effectsEnabled = true
  private var musicVolume: Float = 0.45
  private var effectsVolume: Float = 0.7

  var available: Bool { loop != nil && players.count == allowed.count }

  init() {
    try? session.setCategory(.ambient, mode: .default)
    loop = makePlayer("loop")
    loop?.numberOfLoops = -1
    for name in allowed {
      if let player = makePlayer(name) { players[name] = player }
    }
    let center = NotificationCenter.default
    for name in [UIApplication.didBecomeActiveNotification, UIScene.didActivateNotification] {
      observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
        self?.active = true
        self?.sync()
      })
    }
    for name in [UIApplication.willResignActiveNotification, UIScene.willDeactivateNotification] {
      observers.append(center.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
        self?.active = false
        self?.sync()
      })
    }
    observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification, object: session, queue: .main) { [weak self] note in
      guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
            let type = AVAudioSession.InterruptionType(rawValue: raw) else { return }
      self?.interrupted = type == .began
      self?.sync()
    })
  }

  deinit {
    for observer in observers { NotificationCenter.default.removeObserver(observer) }
    loop?.stop()
    players.values.forEach { $0.stop() }
  }

  private func makePlayer(_ name: String) -> AVAudioPlayer? {
    let asset = "android/app/src/main/res/raw/arcade_\(name).wav"
    // Flutter's iOS bundle places pubspec assets inside App.framework.
    let locations = [
      Bundle.main.bundleURL.appendingPathComponent("Frameworks/App.framework/flutter_assets/\(asset)"),
      Bundle.main.bundleURL.appendingPathComponent("flutter_assets/\(asset)")
    ]
    for url in locations where FileManager.default.fileExists(atPath: url.path) {
      if let player = try? AVAudioPlayer(contentsOf: url) {
        player.prepareToPlay()
        return player
      }
    }
    return nil
  }

  func configure(music: Bool, effects: Bool, musicVolume: Double, effectsVolume: Double) {
    musicEnabled = music
    effectsEnabled = effects
    self.musicVolume = Float(max(0, min(1, musicVolume)))
    self.effectsVolume = Float(max(0, min(1, effectsVolume)))
    sync()
  }

  private func sync() {
    guard active && !interrupted else {
      loop?.pause()
      players.values.forEach { $0.stop(); $0.currentTime = 0 }
      return
    }
    guard musicEnabled && musicVolume > 0 || effectsEnabled && effectsVolume > 0 else {
      loop?.pause()
      players.values.forEach { $0.stop(); $0.currentTime = 0 }
      return
    }
    try? session.setActive(true)
    loop?.volume = musicVolume
    if musicEnabled && musicVolume > 0 {
      if loop?.isPlaying == false { loop?.play() }
    } else {
      loop?.pause()
    }
    if !effectsEnabled || effectsVolume == 0 {
      players.values.forEach { $0.stop(); $0.currentTime = 0 }
    }
  }

  func play(_ name: String) -> Bool {
    guard active && !interrupted && effectsEnabled && effectsVolume > 0,
          let player = players[name] else { return false }
    player.currentTime = 0
    player.volume = effectsVolume
    return player.play()
  }
}
